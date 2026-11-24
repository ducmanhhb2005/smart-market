import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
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
        title: 'Danh sách của tôi',
        subtitle: 'Quản lý các lần đi chợ',
        onRefresh: () => marketRefresh(ref),
        children: [
          MarketPills(
            labels: const ['Tất cả', 'Đang mua', 'Hoàn thành'],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          if (lists.isEmpty)
            MarketEmpty(
              title: family == null
                  ? 'Chưa có nhóm gia đình'
                  : 'Chưa có danh sách phù hợp',
              detail: family == null
                  ? 'Tạo hoặc tham gia nhóm để cùng đi chợ.'
                  : 'Tạo danh sách mới hoặc đổi bộ lọc.',
              icon: Icons.shopping_basket_outlined,
            ),
          for (final list in lists)
            MarketRow(
              title: list.name,
              icon: Icons.shopping_basket_outlined,
              subtitle:
                  "${shownDate(list.text('date'))} · Đã mua ${list.rows('items').where(_purchased).length}/${list.rows('items').length} món",
              onTap: () => pushMarket(context, ShoppingDetail(listId: list.id)),
            ),
          AppCard(
            color: context.colors.primarySoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  'Mọi người cùng đi chợ',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Text(
                  'Chia sẻ danh sách để mỗi người mua đúng phần đã được phân công.',
                ),
              ],
            ),
          ),
          if (family == null)
            AppButton(
              label: 'Đến nhóm gia đình',
              onPressed: () => context.go(AppRoutes.family),
            ),
          if (family?.flag('isOwner') ?? false)
            AppButton(
              label: 'Tạo danh sách mới',
              icon: Icons.add,
              onPressed: () => _editList(context, ref, family: family!),
            ),
        ],
      );
    },
  );
}

bool _purchased(MarketRecord item) => item.text('purchasedAt').isNotEmpty;

void _editList(
  BuildContext context,
  WidgetRef ref, {
  required MarketRecord family,
  MarketRecord? list,
}) {
  pushMarket(
    context,
    MarketEditor(
      title: list == null ? 'Tạo danh sách mua sắm' : 'Sửa danh sách mua sắm',
      subtitle: 'Chia sẻ với ${family.name}',
      button: list == null ? 'Tạo danh sách' : 'Lưu thay đổi',
      fields: [
        MarketField(
          'name',
          'Tên danh sách',
          initial: list?.name ?? '',
          placeholder: 'Đi chợ cuối tuần',
        ),
        MarketField(
          'date',
          'Ngày dự kiến',
          kind: MarketFieldKind.date,
          initial: list?.text('date') ?? marketDate(DateTime.now()),
        ),
        MarketField(
          'note',
          'Mô tả / ghi chú',
          optional: true,
          multiline: true,
          initial: list?.text('note') ?? '',
        ),
      ],
      save: (values) =>
          marketAction(context, ref, 'list.save', {...values, 'id': list?.id}),
      remove: list == null
          ? null
          : () async {
              final removed = await marketAction(context, ref, 'list.delete', {
                'id': list.id,
              });
              return removed;
            },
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
      final bought = items.where(_purchased).length;
      final members = family.rows('members');
      final owner = family.flag('isOwner');
      final user = data.text('userId');
      return MarketPage(
        title: 'Danh sách đi chợ',
        subtitle: shownDate(list.text('date')),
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
        children: [
          MarketPills(
            labels: [
              'Tất cả (${items.length})',
              'Chưa mua (${items.length - bought})',
              'Đã mua ($bought)',
            ],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          Text(list.name, style: Theme.of(context).textTheme.titleLarge),
          if (list.text('note').isNotEmpty) Text(list.text('note')),
          if (items.isEmpty)
            const MarketEmpty(
              title: 'Danh sách đang trống',
              detail: 'Thêm những mặt hàng cần mua.',
              icon: Icons.shopping_basket_outlined,
            ),
          for (final item in items.where(
            (row) => _filter == 0 || (_filter == 2) == _purchased(row),
          ))
            MarketRow(
              title: item.name,
              icon: Icons.shopping_basket_outlined,
              subtitle:
                  "${item.number('quantity')} ${item.text('unit')} · ${members.where((row) => row.id == item.text('assigneeId')).firstOrNull?.name ?? 'Chưa phân công'}",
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
                        setState(() => _toggling.add(item.id));
                        await marketAction(context, ref, 'item.toggle', {
                          'id': item.id,
                          'listId': list.id,
                          'purchased': value ?? false,
                        });
                        if (mounted) setState(() => _toggling.remove(item.id));
                      },
              ),
            ),
          if (owner)
            AppButton(
              label: 'Thêm mặt hàng',
              icon: Icons.add,
              onPressed: () => _editItem(context, ref, data, list),
            ),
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
