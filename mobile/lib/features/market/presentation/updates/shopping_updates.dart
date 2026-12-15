import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_planning.dart';
import 'package:smart_market/features/market/market_update_service.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

typedef PurchaseTarget = ({String listId, String itemId});
typedef FoodSearchTarget = ({String? listId, String category});
typedef _QuickDraft = ({String listId, MarketRecord item, String assignee});
typedef _NewFood = ({String? listId, String name});

class ShoppingUpdates extends ConsumerStatefulWidget {
  const ShoppingUpdates({
    super.key,
    required this.screen,
    required this.snapshot,
    this.data,
  });

  final MarketUpdateScreen screen;
  final MarketRecord snapshot;
  final Object? data;

  @override
  ConsumerState<ShoppingUpdates> createState() => _ShoppingUpdatesState();
}

class _ShoppingUpdatesState extends ConsumerState<ShoppingUpdates> {
  late String? _listId = switch (widget.data) {
    final PurchaseTarget target => target.listId,
    final FoodSearchTarget target => target.listId ?? _lists.firstOrNull?.id,
    final _QuickDraft target => target.listId,
    final _NewFood target => target.listId ?? _lists.firstOrNull?.id,
    final String id when _lists.any((list) => list.id == id) => id,
    _ => _lists.firstOrNull?.id,
  };
  late String _category = switch (widget.data) {
    final FoodSearchTarget target => target.category,
    _ => '',
  };
  String _query = '';
  bool _mine = false;

  MarketRecord get snapshot => widget.snapshot;
  MarketRecord? get _family => snapshot.child('family');
  bool get _owner => _family?.flag('isOwner') == true;
  List<MarketRecord> get _lists => snapshot.rows('lists');
  MarketRecord? get _list =>
      _lists.where((row) => row.id == _listId).firstOrNull;
  String get _scope => "${snapshot.text('userId')}-${_family?.id ?? ''}";
  MarketUpdateService get service => ref.read(marketUpdateServiceProvider);

  List<MarketRecord> get _personalFoods => snapshot.rows('personalFoods');

  Iterable<MarketRecord> get _sharedFoods {
    final personalNames = _personalFoods
        .map((row) => normalizeFood(row.name))
        .toSet();
    return snapshot
        .rows('foods')
        .where((row) => !personalNames.contains(normalizeFood(row.name)));
  }

  Iterable<MarketRecord> get _foods => [..._personalFoods, ..._sharedFoods];

  String _categoryOf(MarketRecord row) =>
      row.text('category').isEmpty ? 'Khác' : row.text('category');

  List<MarketChoice> _choices(List<MarketRecord> rows) => [
    for (final row in rows) MarketChoice(row.id, row.name),
  ];

  Widget _targetList() => DropdownButtonFormField<String>(
    key: ValueKey(_listId),
    initialValue: _list?.id,
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Danh sách đi chợ'),
    items: [
      for (final list in _lists)
        DropdownMenuItem(value: list.id, child: Text(list.name)),
    ],
    onChanged: (value) => setState(() => _listId = value),
  );

  Widget _search() {
    final categories = _foods.map(_categoryOf).toSet().toList()..sort();
    final category = categories.contains(_category) ? _category : '';
    final query = searchFood(_query);
    bool matches(MarketRecord row) =>
        (category.isEmpty || _categoryOf(row) == category) &&
        (searchFood(row.name).contains(query) ||
            searchFood(_categoryOf(row)).contains(query));
    final personal = _personalFoods.where(matches).toList();
    final shared = _sharedFoods.where(matches).toList();
    return UpdatePage(
      screen: widget.screen,
      detail: 'Thêm thực phẩm vào danh sách đi chợ',
      action: UpdateAction(
        'Duyệt theo danh mục',
        () => openUpdate(
          context,
          MarketUpdateScreen.s12,
          data: (listId: _listId, category: ''),
        ),
      ),
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Tìm theo tên thực phẩm',
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: category,
          decoration: const InputDecoration(labelText: 'Danh mục'),
          items: [
            const DropdownMenuItem(value: '', child: Text('Tất cả')),
            for (final category in categories)
              DropdownMenuItem(value: category, child: Text(category)),
          ],
          onChanged: (value) => setState(() => _category = value ?? ''),
        ),
        if (_lists.isNotEmpty) _targetList(),
        if (_owner)
          AppButton(
            label: 'Nhập thực phẩm mới',
            icon: Icons.add,
            variant: AppButtonVariant.secondary,
            onPressed: () => openUpdate(
              context,
              MarketUpdateScreen.s17,
              data: (listId: _listId, name: _query.trim()),
            ),
          ),
        if (personal.isEmpty && shared.isEmpty)
          const UpdateEmpty(
            'Chưa tìm thấy thực phẩm',
            'Thử tìm theo tên hoặc bỏ lọc danh mục.',
            Icons.search_off,
          ),
        if (personal.isNotEmpty) ...[
          const MarketSectionTitle('Thực phẩm của tôi'),
          UpdateCardGrid(
            children: [for (final item in personal) _foodCard(item)],
          ),
        ],
        if (shared.isNotEmpty) ...[
          const MarketSectionTitle('Danh mục thực phẩm'),
          UpdateCardGrid(
            children: [for (final item in shared) _foodCard(item)],
          ),
        ],
      ],
    );
  }

  Widget _foodCard(MarketRecord item) {
    final need = ingredientNeeds(
      [
        MarketRecord({...item.json, 'quantity': 1}),
      ],
      snapshot,
      list: _list,
    ).first;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xxs,
        children: [
          UpdateFoodPhoto(item.name, cover: true),
          Text(item.name, style: textTheme.titleSmall),
          Text(
            "${_categoryOf(item)} · ${item.text('unit')}",
            style: textTheme.bodySmall,
          ),
          if (item.number('quantity') > 0)
            Text(
              "Lần trước: ${updateAmount(item.number('quantity'))} ${item.text('unit')}",
              style: textTheme.bodySmall,
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  need.onList > 0
                      ? 'Có trong danh sách'
                      : need.inStock > 0
                      ? 'Có ${updateAmount(need.inStock)} ${need.unit} trong tủ'
                      : 'Chưa có trong tủ',
                  style: textTheme.bodySmall,
                ),
              ),
              IconButton.filled(
                tooltip: 'Thêm vào danh sách: ${item.name}',
                icon: const Icon(Icons.add, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: context.colors.action,
                  foregroundColor: context.colors.onAction,
                ),
                onPressed: () => openUpdate(
                  context,
                  _owner ? MarketUpdateScreen.s17 : MarketUpdateScreen.s67,
                  data: (listId: _listId ?? '', item: item, assignee: ''),
                ),
              ),
            ],
          ),
          if (need.onList > 0 && need.inStock > 0)
            Text(
              'Có ${updateAmount(need.inStock)} ${need.unit} trong tủ',
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  Widget _browse() {
    final groups = <String, int>{};
    for (final row in _foods) {
      groups.update(_categoryOf(row), (value) => value + 1, ifAbsent: () => 1);
    }
    return UpdatePage(
      screen: widget.screen,
      detail: 'Chọn nhóm thực phẩm cần tìm',
      children: [
        if (groups.isEmpty)
          const UpdateEmpty(
            'Chưa có thực phẩm',
            'Thực phẩm đã thêm và thực phẩm trong danh mục sẽ hiện tại đây.',
            Icons.eco_outlined,
          ),
        if (groups.isNotEmpty)
          UpdateCardGrid(
            children: [
              for (final entry in groups.entries)
                AppCard(
                  onTap: () => openUpdate(
                    context,
                    MarketUpdateScreen.s11,
                    data: (listId: _listId, category: entry.key),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Icon(
                        Icons.category_outlined,
                        color: context.colors.primaryStrong,
                      ),
                      Text(
                        entry.key,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '${entry.value} thực phẩm',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  void _notifySaved(String message) {
    ref.invalidate(marketProvider);
    ref.invalidate(marketReportProvider);
    showAppToast(context, message);
  }

  Widget _createList() => UpdateForm(
    screen: widget.screen,
    draftId: _scope,
    label: 'Tạo danh sách',
    detail: _family?.name,
    fields: [
      const MarketField(
        'name',
        'Tên danh sách',
        placeholder: 'Đi chợ cuối tuần',
      ),
      MarketField(
        'date',
        'Ngày dự kiến',
        kind: MarketFieldKind.date,
        initial: planDay(DateTime.now()),
      ),
      const MarketField(
        'budget',
        'Ngân sách dự kiến (₫)',
        kind: MarketFieldKind.number,
        optional: true,
      ),
      const MarketField('note', 'Ghi chú', optional: true, multiline: true),
    ],
    summary: (_) =>
        const UpdateNote('Ngân sách là mục tiêu chi tiêu do bạn nhập.'),
    submit: (values) async {
      final budget = updateNumber(values['budget'] ?? '');
      if (budget != null) {
        if (budget < 0 || budget > 1000000000) {
          throw const FormatException('Ngân sách không hợp lệ.');
        }
      }
      await service.act('list.save', {
        ...values,
        'budget': budget,
      }, owner: true);
      if (!mounted) return;
      _notifySaved('Đã tạo danh sách đi chợ.');
      _back();
    },
  );

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.marketUpdates);
    }
  }

  Widget _quickAdd() {
    final passed = widget.data;
    final custom = passed is _NewFood ? passed : null;
    final item = passed is _QuickDraft
        ? passed.item
        : custom == null
        ? _foods.firstOrNull
        : null;
    if ((item == null && custom == null) || _lists.isEmpty) {
      return UpdatePage(
        screen: widget.screen,
        action: UpdateAction(
          _lists.isEmpty ? 'Tạo danh sách đi chợ' : 'Tìm thực phẩm',
          () => openUpdate(
            context,
            _lists.isEmpty ? MarketUpdateScreen.s14 : MarketUpdateScreen.s11,
          ),
        ),
        children: const [
          UpdateEmpty(
            'Chưa thể thêm mặt hàng',
            'Chọn thực phẩm và danh sách đích.',
            Icons.shopping_basket_outlined,
          ),
        ],
      );
    }
    final members = _family?.rows('members') ?? [];
    final unit = item?.text('unit') ?? '';
    final quantity = item?.number('quantity') ?? 0;
    final units = catalogChoices(snapshot, 'unit');
    return UpdateForm(
      screen: widget.screen,
      title: item == null ? 'Nhập thực phẩm mới' : null,
      detail: item == null
          ? 'Thêm vào danh sách đi chợ'
          : '${item.name} · ${_categoryOf(item)}',
      draftId: '$_scope-${item?.name ?? 'new-food'}',
      label: 'Thêm vào danh sách',
      allowResubmit: true,
      fields: [
        if (item == null)
          MarketField('name', 'Tên thực phẩm', initial: custom?.name ?? ''),
        MarketField(
          'quantity',
          'Số lượng muốn mua',
          initial: quantity > 0 ? updateAmount(quantity) : '1',
          kind: MarketFieldKind.number,
        ),
        MarketField(
          'unit',
          'Đơn vị tính',
          initial: unit,
          kind: MarketFieldKind.select,
          options: item == null
              ? units
              : [
                  MarketChoice(unit, unit),
                  ...units.where(
                    (option) =>
                        option.value != unit &&
                        convertFoodAmount(1, unit, option.value) != null,
                  ),
                ],
        ),
        if (item == null)
          MarketField(
            'category',
            'Danh mục',
            kind: MarketFieldKind.select,
            optional: true,
            options: catalogChoices(snapshot, 'category'),
          ),
        MarketField(
          'listId',
          'Danh sách đích',
          initial: _list?.id ?? '',
          kind: MarketFieldKind.select,
          options: _choices(_lists),
        ),
        MarketField(
          'assigneeId',
          'Người phụ trách',
          kind: MarketFieldKind.select,
          optional: true,
          options: _choices(members),
        ),
      ],
      submit: (values) async {
        final units = values['unit'] ?? '';
        final quantity = updateNumber(values['quantity'] ?? '');
        if (quantity == null || quantity < 0.001 || units.isEmpty) {
          throw const FormatException('Nhập số lượng lớn hơn 0.');
        }
        final fresh = await service.snapshot(owner: true);
        final listId = values['listId'] ?? '';
        final list = fresh
            .rows('lists')
            .where((row) => row.id == listId)
            .firstOrNull;
        if (list == null) {
          throw const FormatException('Danh sách đích không còn khả dụng.');
        }
        final draft = (
          listId: listId,
          item: MarketRecord({
            'name': item?.name ?? values['name'] ?? '',
            'category': item == null
                ? values['category'] ?? ''
                : _categoryOf(item),
            'unit': units,
            'quantity': quantity,
          }),
          assignee: values['assigneeId'] ?? '',
        );
        final need = ingredientNeeds([draft.item], fresh, list: list).first;
        if (!mounted) return;
        if (need.inStock > 0 || need.onList > 0 || need.unitConflict) {
          openUpdate(context, MarketUpdateScreen.s22, data: draft);
        } else {
          await _saveQuick(draft, quantity);
        }
      },
    );
  }

  Future<void> _saveQuick(_QuickDraft draft, num quantity) async {
    await service.mergeShoppingItem(
      listId: draft.listId,
      food: draft.item,
      quantity: quantity,
      category: _categoryOf(draft.item),
      assigneeId: draft.assignee,
    );
    if (!mounted) return;
    _notifySaved('Đã cập nhật danh sách.');
    context.replace(AppRoutes.marketUpdate('S20'), extra: draft.listId);
  }

  Widget _duplicates() {
    final draft = widget.data;
    if (draft is _QuickDraft) {
      final warning = ingredientNeeds(
        [draft.item],
        snapshot,
        list: _list,
      ).first;
      final recommended = math.max(0, warning.missing);
      return UpdateForm(
        screen: widget.screen,
        label: 'Xác nhận số lượng thêm',
        detail: draft.item.name,
        banner: UpdateNote(
          'Trong tủ: ${updateAmount(warning.inStock)} ${warning.unit}. Đã có trong danh sách: ${updateAmount(warning.onList)} ${warning.unit}.',
          title: 'Đối chiếu trước khi thêm',
          warning: true,
        ),
        fields: [
          MarketField(
            'quantity',
            'Số lượng muốn thêm (${warning.unit})',
            kind: MarketFieldKind.number,
            initial: updateAmount(recommended),
          ),
        ],
        submit: (values) async {
          final quantity = updateNumber(values['quantity'] ?? '');
          if (quantity == null || quantity < 0.001) {
            throw const FormatException(
              'Số lượng bằng 0. Bạn có thể quay lại để bỏ qua mặt hàng.',
            );
          }
          await _saveQuick(draft, quantity);
        },
      );
    }
    final items =
        _list?.rows('items').where((item) => !updatePurchased(item)) ?? [];
    return UpdatePage(
      screen: widget.screen,
      detail: _list?.name,
      action: UpdateAction(
        'Tìm và thêm thực phẩm',
        () => openUpdate(context, MarketUpdateScreen.s11),
      ),
      children: [
        if (_lists.isNotEmpty) _targetList(),
        for (final need in ingredientNeeds(items, snapshot))
          MarketRow(
            title: need.name,
            subtitle:
                'Cần ${updateAmount(need.required)} ${need.unit} · Trong tủ ${updateAmount(need.inStock)} ${need.unit}',
            trailing: Text(
              need.missing > 0 ? 'Thiếu ${updateAmount(need.missing)}' : 'Đủ',
            ),
            icon: Icons.inventory_2_outlined,
          ),
        if (items.isEmpty)
          const UpdateEmpty(
            'Chưa có mặt hàng để đối chiếu',
            'Thêm mặt hàng vào danh sách trước.',
            Icons.playlist_add,
          ),
      ],
    );
  }

  Widget _shoppingMode() {
    final list = _list;
    final items = list?.rows('items') ?? [];
    final bought = items.where(updatePurchased).length;
    final members = {
      for (final member in _family?.rows('members') ?? <MarketRecord>[])
        member.id: member.name,
    };
    final sections = <String, List<MarketRecord>>{};
    for (final item in items) {
      if (!_mine || item.text('assigneeId') == snapshot.text('userId')) {
        (sections[_categoryOf(item)] ??= []).add(item);
      }
    }
    return UpdatePage(
      screen: widget.screen,
      detail: list?.name,
      action: UpdateAction(
        items.isEmpty ? 'Tìm và thêm thực phẩm' : 'Xem tổng kết đi chợ',
        () => openUpdate(
          context,
          items.isEmpty ? MarketUpdateScreen.s65 : MarketUpdateScreen.s23,
          data: list?.id,
        ),
      ),
      children: [
        if (_lists.isNotEmpty) _targetList(),
        HeroCard(
          title: 'Tiến độ đi chợ',
          value: '$bought/${items.length} món đã mua',
          progress: items.isEmpty ? 0 : bought / items.length,
        ),
        MarketPills(
          labels: const ['Theo quầy', 'Việc của tôi'],
          selected: _mine ? 1 : 0,
          onSelected: (value) => setState(() => _mine = value == 1),
        ),
        if (sections.isEmpty)
          const UpdateEmpty(
            'Chưa có mặt hàng',
            'Thêm mặt hàng hoặc đổi bộ lọc để bắt đầu.',
            Icons.shopping_basket_outlined,
          ),
        for (final section in sections.entries) ...[
          MarketSectionTitle(section.key),
          for (final item in section.value)
            MarketRow(
              title: item.name,
              subtitle:
                  "${updateAmount(item.number('quantity'))} ${item.text('unit')} · ${members[item.text('assigneeId')] ?? 'Chưa phân công'}",
              icon: Icons.checklist_outlined,
              lead: SizedBox.square(
                dimension: 52,
                child: Checkbox(
                  value: updatePurchased(item),
                  semanticLabel: 'Ghi nhận ${item.name}',
                  onChanged: (_) => _openPurchase(list!, item),
                ),
              ),
              onTap: () => _openPurchase(list!, item),
            ),
        ],
        if (list != null) ...[
          TextButton(
            onPressed: () =>
                openUpdate(context, MarketUpdateScreen.s22, data: list.id),
            child: const Text('Kiểm tra món đang có trong tủ'),
          ),
          TextButton(
            onPressed: () =>
                openUpdate(context, MarketUpdateScreen.s24, data: list.id),
            child: const Text('Lịch sử danh sách'),
          ),
        ],
      ],
    );
  }

  void _openPurchase(MarketRecord list, MarketRecord item) {
    final permitted =
        _owner ||
        (item.text('assigneeId').isEmpty ||
            item.text('assigneeId') == snapshot.text('userId'));
    openUpdate(
      context,
      permitted ? MarketUpdateScreen.s21 : MarketUpdateScreen.s67,
      data: (listId: list.id, itemId: item.id),
    );
  }

  Widget _purchase() {
    final target = widget.data;
    final list = _list;
    final item = target is PurchaseTarget
        ? list
              ?.rows('items')
              .where((row) => row.id == target.itemId)
              .firstOrNull
        : list?.rows('items').firstOrNull;
    if (item == null || list == null) {
      return UpdatePage(
        screen: widget.screen,
        action: UpdateAction(
          'Mở chế độ đi chợ',
          () => openUpdate(context, MarketUpdateScreen.s20),
        ),
        children: const [
          UpdateEmpty(
            'Chưa chọn mặt hàng',
            'Mở danh sách để chọn món cần ghi nhận.',
            Icons.shopping_basket_outlined,
          ),
        ],
      );
    }
    return UpdateForm(
      screen: widget.screen,
      detail: item.name,
      draftId: '$_scope-${item.id}',
      label: 'Xác nhận đã mua',
      banner: UpdateNote(
        "Dự kiến ${updateAmount(item.json['plannedQuantity'] as num? ?? item.number('quantity'))} ${item.text('unit')}",
        title: 'Kế hoạch mua',
      ),
      fields: [
        MarketField(
          'quantity',
          "Số lượng thực mua (${item.text('unit')})",
          kind: MarketFieldKind.number,
          initial: updateAmount(item.number('quantity')),
        ),
        MarketField(
          'price',
          'Đơn giá thực tế (₫)',
          optional: true,
          kind: MarketFieldKind.number,
          initial: item.json['unitPrice']?.toString() ?? '',
        ),
        const MarketField('store', 'Nơi mua (tùy chọn)', optional: true),
        const MarketField(
          'import',
          'Thêm vào tủ lạnh sau khi mua',
          kind: MarketFieldKind.select,
          initial: 'no',
          options: [MarketChoice('no', 'Để sau'), MarketChoice('yes', 'Có')],
        ),
      ],
      summary: (values) {
        final quantity = updateNumber(values['quantity'] ?? '');
        final price = updateNumber(values['price'] ?? '');
        return UpdateNote(
          quantity == null || price == null || price < 0
              ? 'Chưa có thành tiền. Bạn có thể bổ sung giá sau.'
              : 'Thành tiền ${updateMoney((quantity * price).round())}',
        );
      },
      submit: (values) async {
        final quantity = updateNumber(values['quantity'] ?? '');
        final price = updateNumber(values['price'] ?? '');
        if (quantity == null ||
            quantity < .001 ||
            (price != null && price < 0)) {
          throw const FormatException(
            'Số lượng phải lớn hơn 0. Đơn giá phải từ 0 trở lên.',
          );
        }
        await service.recordPurchase(
          listId: list.id,
          itemId: item.id,
          quantity: quantity,
          unitPrice: price,
          store: values['store'],
        );
        if (!mounted) return;
        _notifySaved('Đã ghi nhận mua thực tế.');
        openUpdate(
          context,
          values['import'] == 'yes'
              ? MarketUpdateScreen.s30
              : MarketUpdateScreen.s23,
          data: list.id,
        );
      },
    );
  }

  Widget _completion() {
    final list = _list;
    final items = list?.rows('items') ?? [];
    final paid = items.where(updatePurchased).toList();
    final priced = paid.where((item) => item.json['cost'] is num);
    final total = priced.fold<num>(0, (sum, item) => sum + item.number('cost'));
    return UpdatePage(
      screen: widget.screen,
      detail: list?.name,
      action: UpdateAction(
        'Chọn hàng nhập vào tủ',
        paid.isEmpty
            ? null
            : () => openUpdate(context, MarketUpdateScreen.s30, data: list?.id),
      ),
      children: [
        if (_lists.isNotEmpty) _targetList(),
        Row(
          spacing: AppSpacing.xs,
          children: [
            Expanded(
              child: MarketMetric(
                label: 'Đã mua',
                value: '${paid.length}/${items.length}',
              ),
            ),
            Expanded(
              child: MarketMetric(
                label: 'Chi tiêu thực',
                value: updateMoney(total),
              ),
            ),
          ],
        ),
        if (list?.json['budget'] case final num budget)
          UpdateNote('Ngân sách dự kiến ${updateMoney(budget)}'),
        if (paid.length > priced.length)
          UpdateNote(
            '${paid.length - priced.length} món chưa ghi nhận giá mua.',
            warning: true,
          ),
        for (final item in paid)
          MarketRow(
            title: item.name,
            subtitle:
                "${updateAmount(item.number('quantity'))} ${item.text('unit')}",
            icon: Icons.receipt_long_outlined,
            trailing: Text(
              item.json['cost'] == null
                  ? 'Chưa có giá'
                  : updateMoney(item.number('cost')),
            ),
          ),
        if (paid.isEmpty)
          const UpdateEmpty(
            'Chưa ghi nhận lần mua',
            'Chạm vào mặt hàng trong chế độ đi chợ để ghi nhận.',
            Icons.receipt_long_outlined,
          ),
      ],
    );
  }

  Widget _history() {
    final list = _list;
    final history = snapshot
        .rows('listHistory')
        .where((entry) => entry.text('listId') == list?.id)
        .toList();
    final purchases = list?.rows('items').where(updatePurchased).toList() ?? [];
    purchases.sort(
      (a, b) => b.text('purchasedAt').compareTo(a.text('purchasedAt')),
    );
    return UpdatePage(
      screen: widget.screen,
      detail: list?.name,
      children: [
        if (_lists.isNotEmpty) _targetList(),
        if (history.isEmpty && purchases.isEmpty)
          const UpdateEmpty(
            'Chưa có hoạt động',
            'Các thao tác đi chợ sẽ xuất hiện tại đây.',
            Icons.history,
          ),
        for (final entry in history)
          MarketRow(
            title: entry.text('title'),
            subtitle:
                "${shownDate(entry.text('date'))} · ${entry.text('detail')}",
            icon: Icons.history,
          ),
        if (history.isEmpty)
          for (final item in purchases)
            MarketRow(
              title: 'Đã mua ${item.name}',
              subtitle: shownDate(item.text('purchasedAt')),
              icon: Icons.history,
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_owner &&
        {
          MarketUpdateScreen.s14,
          MarketUpdateScreen.s17,
          MarketUpdateScreen.s22,
        }.contains(widget.screen)) {
      return const UpdatePage(
        screen: MarketUpdateScreen.s67,
        children: [
          UpdateEmpty(
            'Cần quyền trưởng nhóm',
            'Trưởng nhóm quản lý các danh sách đi chợ.',
            Icons.lock_outline,
          ),
        ],
      );
    }
    return switch (widget.screen) {
      MarketUpdateScreen.s11 => _search(),
      MarketUpdateScreen.s12 => _browse(),
      MarketUpdateScreen.s14 => _createList(),
      MarketUpdateScreen.s17 => _quickAdd(),
      MarketUpdateScreen.s20 => _shoppingMode(),
      MarketUpdateScreen.s21 => _purchase(),
      MarketUpdateScreen.s22 => _duplicates(),
      MarketUpdateScreen.s23 => _completion(),
      MarketUpdateScreen.s24 => _history(),
      MarketUpdateScreen.s65 => UpdatePage(
        screen: widget.screen,
        action: UpdateAction(
          'Tìm và thêm thực phẩm',
          () => openUpdate(
            context,
            MarketUpdateScreen.s11,
            data: (listId: _listId, category: ''),
          ),
        ),
        children: const [
          UpdateEmpty(
            'Danh sách chưa có món',
            'Thêm từ tìm kiếm thực phẩm hoặc từ nguyên liệu còn thiếu trong thực đơn.',
            Icons.shopping_basket_outlined,
          ),
        ],
      ),
      _ => throw ArgumentError.value(widget.screen),
    };
  }
}
