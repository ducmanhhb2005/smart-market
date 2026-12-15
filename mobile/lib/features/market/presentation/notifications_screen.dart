import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/ui/ui.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) {
      final kinds = ['', 'expiry', 'assignment'];
      final notifications = data
          .rows('notifications')
          .where((row) => _filter == 0 || row.text('kind') == kinds[_filter]);
      final today = marketDate(DateTime.now());
      bool current(MarketRecord row) =>
          (DateTime.tryParse(row.text('date'))?.toLocal().toIso8601String() ??
                  '')
              .startsWith(today);
      Widget notification(MarketRecord row) => MarketRow(
        title: row.text('title'),
        subtitle: row.text('detail'),
        icon: switch (row.text('kind')) {
          'expiry' => Icons.warning_amber_rounded,
          'assignment' => Icons.assignment_ind_outlined,
          'meal' => Icons.restaurant_menu_outlined,
          _ => Icons.notifications_none_outlined,
        },
      );
      return MarketPage(
        title: 'Thông báo & phân công',
        subtitle: 'Cập nhật của gia đình bạn',
        back: true,
        onRefresh: () => marketRefresh(ref),
        footer: AppButton(
          label: 'Cài đặt thông báo',
          icon: Icons.settings_outlined,
          onPressed: () =>
              pushMarket(context, const NotificationSettingsScreen()),
        ),
        children: [
          MarketPills(
            labels: const ['Tất cả', 'Sắp hết hạn', 'Phân công'],
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
          ),
          if (notifications.isEmpty)
            const MarketEmpty(
              title: 'Chưa có thông báo',
              detail: 'Các cập nhật và nhắc nhở sẽ xuất hiện ở đây.',
              icon: Icons.notifications_none,
            ),
          if (notifications.any(current)) ...[
            const MarketSectionTitle('Hôm nay'),
            ...notifications.where(current).map(notification),
          ],
          if (notifications.any((row) => !current(row))) ...[
            const MarketSectionTitle('Trước đó'),
            ...notifications.where((row) => !current(row)).map(notification),
          ],
        ],
      );
    },
  );
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => MarketDataView(
    builder: (context, ref, data) =>
        _SettingsForm(initial: data.child('settings')?.json ?? const {}),
  );
}

const _preferences = [
  ('expiry', 'Sắp hết hạn', 'Thông báo trước khi quá hạn'),
  ('assignment', 'Nhận phân công', 'Khi có mặt hàng được giao'),
  ('meal', 'Lịch bữa ăn', 'Nhắc các món có trong thực đơn hôm nay'),
  ('activity', 'Hoạt động nhóm', 'Thay đổi danh sách chung'),
];

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.initial});
  final MarketJson initial;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  late final _values = Map<String, Object?>.of(widget.initial);
  bool _saving = false;

  @override
  Widget build(BuildContext context) => MarketPage(
    title: 'Cài đặt thông báo',
    subtitle: 'Thiết lập cách nhận lời nhắc',
    back: true,
    footer: AppButton(
      label: 'Lưu cài đặt',
      isLoading: _saving,
      onPressed: () async {
        setState(() => _saving = true);
        final ok = await marketAction(
          context,
          ref,
          'preferences.save',
          _values,
        );
        if (!context.mounted || !mounted) return;
        if (ok) {
          Navigator.pop(context);
        } else {
          setState(() => _saving = false);
        }
      },
    ),
    children: [
      for (final (key, title, detail) in _preferences)
        AppCard(
          padding: EdgeInsets.zero,
          child: SwitchListTile(
            title: Text(title),
            subtitle: Text(detail),
            value: _values[key] == true,
            onChanged: _saving
                ? null
                : (value) => setState(() => _values[key] = value),
          ),
        ),
      Text(
        'Thời gian nhắc hết hạn',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      DropdownButtonFormField<int>(
        initialValue: _values['reminderDays'] as int? ?? 3,
        items: [
          for (var days = 1; days <= 30; days++)
            DropdownMenuItem(value: days, child: Text('Trước $days ngày')),
        ],
        onChanged: _saving
            ? null
            : (value) => setState(() => _values['reminderDays'] = value ?? 3),
      ),
    ],
  );
}
