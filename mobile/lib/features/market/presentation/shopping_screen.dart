import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/shopping_updates.dart';
import 'package:smart_market/ui/ui.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  var _filter = 0;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final family = data.child('family');
      final all = data.rows('lists')
        ..sort((a, b) => b.text('date').compareTo(a.text('date')));
      final lists = all.where((list) {
        final items = list.rows('items');
        final complete = items.isNotEmpty && items.every(_purchased);
        return _filter == 0 || (_filter == 2 ? complete : !complete);
      }).toList();
      return MarketPage(
        title: 'Danh sách đi chợ',
        subtitle: 'Theo dõi tiến độ mua sắm của gia đình',
        onRefresh: () => marketRefresh(ref),
        footer: switch (family) {
          null => AppButton(
            label: 'Đến nhóm gia đình',
            onPressed: () => context.go(AppRoutes.family),
          ),
          final family when family.flag('isOwner') => AppButton(
            label: all.isEmpty ? 'Tạo danh sách đầu tiên' : 'Tạo danh sách mới',
            icon: Icons.add,
            onPressed: () => _editList(context, ref, family: family),
          ),
          _ => null,
        },
        children: [
          MarketRow(
            title: 'Tìm thực phẩm',
            icon: Icons.search,
            onTap: () => openUpdate(context, MarketUpdateScreen.s11),
          ),
          MarketPills(
            labels: const ['Tất cả', 'Đang mua', 'Hoàn thành'],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          if (lists.isEmpty)
            MarketEmpty(
              title: family == null
                  ? 'Chưa có nhóm gia đình'
                  : all.isEmpty
                  ? 'Chưa có danh sách mua sắm'
                  : 'Chưa có danh sách phù hợp',
              detail: family == null
                  ? 'Tạo hoặc tham gia nhóm để cùng đi chợ.'
                  : all.isEmpty
                  ? 'Danh sách chung của gia đình sẽ xuất hiện tại đây.'
                  : 'Chọn bộ lọc khác để xem thêm danh sách.',
              icon: Icons.shopping_basket_outlined,
            ),
          for (final list in lists)
            _ShoppingSummary(
              list: list,
              onTap: () => pushMarket(context, ShoppingDetail(listId: list.id)),
            ),
        ],
      );
    },
  );
}

bool _purchased(MarketRecord item) => item.text('purchasedAt').isNotEmpty;

class _ShoppingSummary extends StatelessWidget {
  const _ShoppingSummary({required this.list, required this.onTap});

  final MarketRecord list;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = list.rows('items');
    final bought = items.where(_purchased).length;
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            children: [
              Expanded(child: Text(list.name, style: text.titleMedium)),
              Icon(
                Icons.chevron_right_rounded,
                color: context.colors.primaryStrong,
              ),
            ],
          ),
          Text(
            "${shownDate(list.text('date'))} · $bought/${items.length} món đã mua",
            style: text.bodySmall,
          ),
          LinearProgressIndicator(
            value: items.isEmpty ? 0 : bought / items.length,
          ),
        ],
      ),
    );
  }
}

void _editList(
  BuildContext context,
  WidgetRef ref, {
  required MarketRecord family,
  MarketRecord? list,
}) {
  if (list == null) {
    openUpdate(context, MarketUpdateScreen.s14);
    return;
  }
  pushMarket(
    context,
    MarketEditor(
      title: 'Sửa danh sách mua sắm',
      subtitle: 'Chia sẻ với ${family.name}',
      button: 'Lưu thay đổi',
      fields: [
        MarketField(
          'name',
          'Tên danh sách',
          initial: list.name,
          placeholder: 'Đi chợ cuối tuần',
        ),
        MarketField(
          'date',
          'Ngày dự kiến',
          kind: MarketFieldKind.date,
          initial: list.text('date'),
        ),
        MarketField(
          'note',
          'Mô tả / ghi chú',
          optional: true,
          multiline: true,
          initial: list.text('note'),
        ),
      ],
      save: (values) =>
          marketAction(context, ref, 'list.save', {...values, 'id': list.id}),
      remove: () => marketAction(context, ref, 'list.delete', {'id': list.id}),
    ),
  );
}

class ShoppingDetail extends StatefulWidget {
  const ShoppingDetail({super.key, required this.listId});

  final String listId;

  @override
  State<ShoppingDetail> createState() => _ShoppingDetailState();
}

class _ShoppingDetailState extends State<ShoppingDetail> {
  int _filter = 0;
  final _toggling = <String>{};

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final list = data
          .rows('lists')
          .where((row) => row.id == widget.listId)
          .firstOrNull;
      final family = data.child('family');
      if (list == null || family == null) {
        return const MarketPage(
          title: 'Danh sách đi chợ',
          back: true,
          children: [
            MarketEmpty(
              title: 'Danh sách không còn khả dụng',
              detail: 'Quay lại để xem các danh sách khác.',
            ),
          ],
        );
      }
      final items = list.rows('items');
      final purchases = items.where(_purchased).toList();
      final bought = purchases.length;
      final priced = purchases.where((item) => item.json['cost'] is num);
      final spend = priced.fold<num>(
        0,
        (sum, item) => sum + item.number('cost'),
      );
      final currency = NumberFormat.currency(
        locale: 'vi_VN',
        symbol: '₫',
        decimalDigits: 0,
      );
      final membersById = {
        for (final member in family.rows('members')) member.id: member.name,
      };
      final user = data.text('userId');
      final sections = <String, List<MarketRecord>>{};
      for (final item in items) {
        final visible = switch (_filter) {
          1 => item.text('assigneeId') == user,
          2 => !_purchased(item),
          3 => _purchased(item),
          _ => true,
        };
        if (!visible) continue;
        final category = item.text('category');
        (sections[category.isEmpty ? 'Khác' : category] ??= []).add(item);
      }
      final owner = family.flag('isOwner');
      return MarketPage(
        title: list.name,
        subtitle: '${shownDate(list.text('date'))} · ${family.name}',
        back: true,
        trailing: owner
            ? IconButton(
                tooltip: 'Sửa danh sách',
                onPressed: () =>
                    _editList(context, ref, family: family, list: list),
                icon: const Icon(Icons.edit_outlined),
              )
            : null,
        onRefresh: () => marketRefresh(ref),
        footer: owner
            ? AppButton(
                label: 'Thêm mặt hàng',
                icon: Icons.add,
                onPressed: () => _editItem(context, ref, data, list),
              )
            : null,
        children: [
          HeroCard(
            title: 'Tiến độ đi chợ',
            value: '$bought/${items.length} món đã mua',
            caption: priced.isEmpty
                ? 'Chưa ghi nhận giá mua'
                : 'Đã chi ${currency.format(spend)} · ${priced.length}/$bought món có giá',
            progress: items.isEmpty ? 0 : bought / items.length,
          ),
          MarketRow(
            title: items.isEmpty
                ? 'Tìm và thêm thực phẩm'
                : 'Chế độ đang đi chợ',
            icon: Icons.checklist_outlined,
            onTap: () => openUpdate(
              context,
              items.isEmpty ? MarketUpdateScreen.s65 : MarketUpdateScreen.s20,
              data: list.id,
            ),
          ),
          MarketRow(
            title: 'Lịch sử danh sách',
            icon: Icons.history,
            onTap: () =>
                openUpdate(context, MarketUpdateScreen.s24, data: list.id),
          ),
          MarketPills(
            labels: [
              'Theo quầy',
              'Việc của tôi',
              'Chưa mua (${items.length - bought})',
              'Đã mua ($bought)',
            ],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          if (list.text('note').isNotEmpty)
            AppCard(child: Text(list.text('note'))),
          if (items.isEmpty)
            const MarketEmpty(
              title: 'Danh sách đang trống',
              detail: 'Thêm những mặt hàng cần mua.',
              icon: Icons.shopping_basket_outlined,
            )
          else if (sections.isEmpty)
            const MarketEmpty(
              title: 'Không có mặt hàng trong bộ lọc này',
              detail: 'Chọn bộ lọc khác để xem mặt hàng.',
            ),
          for (final section in sections.entries) ...[
            MarketSectionTitle(section.key),
            for (final item in section.value)
              MarketRow(
                title: item.name,
                icon: Icons.shopping_basket_outlined,
                subtitle:
                    "${item.number('quantity')} ${item.text('unit')} · ${membersById[item.text('assigneeId')] ?? 'Chưa phân công'}",
                onTap: owner
                    ? () => _editItem(context, ref, data, list, item)
                    : null,
                lead: Checkbox(
                  value: _purchased(item),
                  semanticLabel: item.name,
                  onChanged:
                      _toggling.contains(item.id) ||
                          (!owner &&
                              item.text('assigneeId').isNotEmpty &&
                              item.text('assigneeId') != user)
                      ? null
                      : (value) async {
                          if (value == true) {
                            final PurchaseTarget target = (
                              listId: list.id,
                              itemId: item.id,
                            );
                            openUpdate(
                              context,
                              MarketUpdateScreen.s21,
                              data: target,
                            );
                            return;
                          }
                          setState(() => _toggling.add(item.id));
                          await marketAction(context, ref, 'item.toggle', {
                            'id': item.id,
                            'listId': list.id,
                            'purchased': value ?? false,
                          });
                          if (mounted) {
                            setState(() => _toggling.remove(item.id));
                          }
                        },
                ),
              ),
          ],
        ],
      );
    },
  );
}

void _editItem(
  BuildContext context,
  WidgetRef ref,
  MarketRecord data,
  MarketRecord list, [
  MarketRecord? item,
]) {
  final members = data.child('family')!.rows('members');
  pushMarket(
    context,
    MarketEditor(
      title: item == null ? 'Thêm mặt hàng' : 'Chỉnh sửa mặt hàng',
      subtitle: 'Danh sách: ${list.name}',
      button: item == null ? 'Lưu mặt hàng' : 'Lưu thay đổi',
      banner: item == null
          ? TextButton(
              onPressed: () => openUpdate(
                context,
                MarketUpdateScreen.s11,
                data: (listId: list.id, category: ''),
              ),
              child: const Text('Thêm nhanh từ danh mục thực phẩm'),
            )
          : null,
      fields: [
        MarketField(
          'name',
          'Tên mặt hàng',
          initial: item?.name ?? '',
          placeholder: 'Ví dụ: Cà chua, trứng gà',
        ),
        MarketField(
          'quantity',
          'Số lượng',
          kind: MarketFieldKind.number,
          initial: item?.number('quantity').toString() ?? '',
        ),
        MarketField(
          'unit',
          'Đơn vị tính',
          kind: MarketFieldKind.select,
          options: catalogChoices(data, 'unit'),
          initial: item?.text('unit') ?? '',
        ),
        MarketField(
          'category',
          'Danh mục',
          kind: MarketFieldKind.select,
          options: catalogChoices(data, 'category'),
          initial: item?.text('category') ?? '',
          optional: true,
        ),
        MarketField(
          'assigneeId',
          'Người phụ trách',
          kind: MarketFieldKind.select,
          options: [
            for (final member in members) MarketChoice(member.id, member.name),
          ],
          initial: item?.text('assigneeId') ?? '',
          optional: true,
        ),
        MarketField(
          'cost',
          'Giá mua (₫)',
          kind: MarketFieldKind.number,
          initial: item?.json['cost']?.toString() ?? '',
          optional: true,
        ),
        MarketField(
          'note',
          'Ghi chú',
          optional: true,
          initial: item?.text('note') ?? '',
        ),
        if (item != null)
          MarketField(
            'purchased',
            'Đã mua hàng?',
            kind: MarketFieldKind.select,
            initial: _purchased(item) ? 'yes' : 'no',
            options: const [
              MarketChoice('yes', 'Đã mua'),
              MarketChoice('no', 'Chưa mua'),
            ],
          ),
      ],
      save: (values) => marketAction(context, ref, 'item.save', {
        ...values,
        'id': item?.id,
        'listId': list.id,
        'purchased': values['purchased'] == 'yes',
      }),
      remove: item == null
          ? null
          : () => marketAction(context, ref, 'item.delete', {
              'id': item.id,
              'listId': list.id,
            }),
    ),
  );
}
