import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

const _locations = [
  MarketChoice('chilled', 'Ngăn mát'),
  MarketChoice('frozen', 'Ngăn đông'),
  MarketChoice('shelf', 'Kệ ngoài'),
];

String _location(MarketRecord item) =>
    _locations
        .where((value) => value.value == item.text('location'))
        .firstOrNull
        ?.label ??
    '';

int daysLeft(String value) {
  final expiry = DateTime.tryParse(value);
  final now = DateTime.now();
  if (expiry == null) return 0;
  return DateTime.utc(
    expiry.year,
    expiry.month,
    expiry.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
}

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  var _index = 0;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final all = data.rows('fridge')
        ..sort((a, b) => a.text('expiresOn').compareTo(b.text('expiresOn')));
      final items = all
          .where(
            (item) =>
                _index == 0 ||
                item.text('location') == _locations[_index - 1].value,
          )
          .toList();
      final expiring = all.where((item) {
        final expiry = item.text('expiresOn');
        final days = daysLeft(expiry);
        return expiry.isNotEmpty && days >= 0 && days <= 3;
      }).length;
      final family = data.child('family');
      return MarketPage(
        title: 'Tủ lạnh của tôi',
        subtitle: 'Theo dõi thực phẩm và hạn sử dụng',
        onRefresh: () => marketRefresh(ref),
        footer: family == null
            ? AppButton(
                label: 'Đến nhóm gia đình',
                onPressed: () => context.go(AppRoutes.family),
              )
            : AppButton(
                label: 'Thêm thực phẩm',
                icon: Icons.add,
                onPressed: () => _editFridge(context, ref, data),
              ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Expanded(
                child: MarketMetric(
                  label: 'Đang lưu trữ',
                  value: '${all.length} món',
                ),
              ),
              Expanded(
                child: MarketMetric(
                  label: 'Hết hạn trong 3 ngày',
                  value: '$expiring món',
                  highlight: true,
                ),
              ),
            ],
          ),
          if (family != null) ...[
            MarketRow(
              title: 'Nhập hàng vừa mua',
              icon: Icons.move_to_inbox_outlined,
              onTap: () => openUpdate(context, MarketUpdateScreen.s30),
            ),
            MarketRow(
              title: 'Cảnh báo hạn dùng',
              icon: Icons.event_outlined,
              onTap: () => openUpdate(context, MarketUpdateScreen.s31),
            ),
          ],
          MarketPills(
            labels: ['Tất cả', ..._locations.map((value) => value.label)],
            selected: _index,
            onSelected: (value) => setState(() => _index = value),
          ),
          if (items.isNotEmpty) const MarketSectionTitle('Ưu tiên sử dụng'),
          if (items.isEmpty)
            MarketEmpty(
              title: 'Chưa có thực phẩm',
              detail: family == null
                  ? 'Bạn cần tham gia một nhóm gia đình.'
                  : 'Thêm thực phẩm để theo dõi hạn sử dụng.',
              icon: Icons.kitchen_outlined,
            ),
          for (final item in items)
            MarketRow(
              title: item.name,
              icon: switch (item.text('location')) {
                'frozen' => Icons.ac_unit_outlined,
                'shelf' => Icons.inventory_2_outlined,
                _ => Icons.eco_outlined,
              },
              subtitle:
                  "${item.number('quantity')} ${item.text('unit')} · ${_location(item)}",
              trailing: _ExpiryBadge(days: daysLeft(item.text('expiresOn'))),
              onTap: () => pushMarket(context, _FridgeDetail(id: item.id)),
            ),
        ],
      );
    },
  );
}

class _ExpiryBadge extends StatelessWidget {
  const _ExpiryBadge({required this.days});
  final int days;

  @override
  Widget build(BuildContext context) {
    final (String label, Color background, Color foreground) = switch (days) {
      < 0 => (
        'Quá hạn',
        context.colors.dangerSoft,
        context.colors.dangerStrong,
      ),
      0 => (
        'Hôm nay',
        context.colors.warningSoft,
        context.colors.warningStrong,
      ),
      <= 3 => (
        'Còn $days ngày',
        context.colors.warningSoft,
        context.colors.warningStrong,
      ),
      _ => (
        'Còn $days ngày',
        context.colors.primarySoft,
        context.colors.primaryStrong,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxsPlus,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}

class _FridgeDetail extends StatelessWidget {
  const _FridgeDetail({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final item = data.rows('fridge').where((row) => row.id == id).firstOrNull;
      if (item == null) {
        return const MarketPage(
          title: 'Chi tiết thực phẩm',
          back: true,
          children: [
            MarketEmpty(
              title: 'Đã lấy hết khỏi tủ lạnh',
              detail: 'Quay lại để xem thực phẩm đang lưu trữ.',
            ),
          ],
        );
      }
      return MarketPage(
        title: item.name,
        subtitle: _location(item),
        back: true,
        children: [
          AppCard(
            color: context.colors.primarySoft,
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(
                  Icons.eco_outlined,
                  size: 36,
                  color: context.colors.primaryStrong,
                ),
                Expanded(
                  child: Text(
                    "${item.number('quantity')} ${item.text('unit')}",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                _ExpiryBadge(days: daysLeft(item.text('expiresOn'))),
              ],
            ),
          ),
          const MarketSectionTitle('Thông tin lưu trữ'),
          MarketRow(
            title: 'Ngày nhập',
            subtitle: shownDate(item.text('storedOn')),
            icon: Icons.calendar_today_outlined,
          ),
          MarketRow(
            title: 'Hạn sử dụng',
            subtitle: shownDate(item.text('expiresOn')),
            icon: Icons.event_available_outlined,
          ),
          MarketRow(
            title: 'Vị trí lưu trữ',
            subtitle: _location(item),
            icon: Icons.kitchen_outlined,
          ),
          AppButton(
            label: 'Đã sử dụng / Bỏ đi',
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                openUpdate(context, MarketUpdateScreen.s29, data: item.id),
          ),
          AppButton(
            label: 'Sửa thông tin thực phẩm',
            onPressed: () => _editFridge(context, ref, data, item),
          ),
        ],
      );
    },
  );
}

void _editFridge(
  BuildContext context,
  WidgetRef ref,
  MarketRecord data, [
  MarketRecord? item,
]) {
  if (item == null) {
    openUpdate(context, MarketUpdateScreen.s26);
    return;
  }
  pushMarket(
    context,
    MarketEditor(
      title: 'Sửa thực phẩm tủ lạnh',
      button: 'Lưu thay đổi',
      fields: [
        MarketField(
          'name',
          'Tên thực phẩm',
          initial: item.name,
          placeholder: 'Ví dụ: Rau cải',
        ),
        MarketField(
          'quantity',
          'Số lượng',
          kind: MarketFieldKind.number,
          initial: item.number('quantity').toString(),
        ),
        MarketField(
          'unit',
          'Đơn vị',
          kind: MarketFieldKind.select,
          options: catalogChoices(data, 'unit'),
          initial: item.text('unit'),
        ),
        MarketField(
          'category',
          'Danh mục',
          kind: MarketFieldKind.select,
          options: catalogChoices(data, 'category'),
          initial: item.text('category'),
          optional: true,
        ),
        MarketField(
          'location',
          'Vị trí lưu trữ',
          kind: MarketFieldKind.select,
          options: _locations,
          initial: item.text('location'),
        ),
        MarketField(
          'storedOn',
          'Ngày nhập',
          kind: MarketFieldKind.date,
          initial: item.text('storedOn'),
        ),
        MarketField(
          'expiresOn',
          'Hạn sử dụng',
          kind: MarketFieldKind.date,
          initial: item.text('expiresOn'),
        ),
      ],
      save: (values) =>
          marketAction(context, ref, 'fridge.save', {...values, 'id': item.id}),
      remove: () =>
          marketAction(context, ref, 'fridge.delete', {'id': item.id}),
    ),
  );
}
