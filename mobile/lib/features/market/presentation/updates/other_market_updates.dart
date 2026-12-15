import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

typedef _ReceiptFilter = ({String? listId, int period, DateTimeRange? range});

class OtherMarketUpdates extends ConsumerStatefulWidget {
  const OtherMarketUpdates({
    super.key,
    required this.screen,
    required this.snapshot,
    this.data,
  });

  final MarketUpdateScreen screen;
  final MarketRecord snapshot;
  final Object? data;

  @override
  ConsumerState<OtherMarketUpdates> createState() => _OtherMarketUpdatesState();
}

class _OtherMarketUpdatesState extends ConsumerState<OtherMarketUpdates> {
  _ReceiptFilter? get receiptFilter =>
      widget.data is _ReceiptFilter ? widget.data as _ReceiptFilter : null;
  late var _period = receiptFilter?.period ?? 0;
  late DateTimeRange? _range = receiptFilter?.range;
  String? _selectedMember;
  bool _busy = false;
  bool _email = false;
  String? _error;

  MarketRecord get snapshot => widget.snapshot;
  MarketRecord? get family => snapshot.child('family');
  bool get owner => family?.flag('isOwner') == true;
  MarketUpdateService get service => ref.read(marketUpdateServiceProvider);
  String get draftScope => "${snapshot.text('userId')}-${family?.id ?? ''}";

  Widget _createGroup() => UpdateForm(
    screen: widget.screen,
    label: 'Tạo nhóm gia đình',
    detail: 'Cùng lên thực đơn và chia việc đi chợ',
    draftId: draftScope,
    fields: const [
      MarketField('name', 'Tên nhóm', placeholder: 'Nhà mình'),
      MarketField(
        'description',
        'Ghi chú về nhóm',
        multiline: true,
        optional: true,
      ),
    ],
    summary: (_) =>
        const UpdateNote('Mã mời được tạo sau khi nhóm gia đình được lưu.'),
    submit: (values) async {
      final fresh = await service.snapshot();
      if (fresh.child('family') != null) {
        throw const FormatException('Bạn đã tham gia một nhóm gia đình.');
      }
      await service.act('family.create', values);
      if (!mounted) return;
      ref.invalidate(marketProvider);
      showAppToast(context, 'Đã tạo nhóm gia đình.');
      context.go(AppRoutes.family);
    },
  );

  Widget _invite() {
    final group = family;
    if (!owner || group == null) return _forbidden();
    final code = group.text('inviteCode');
    final invite = _email
        ? UpdateForm(
            screen: widget.screen,
            label: 'Gửi lời mời',
            detail: group.name,
            banner: _inviteMode(),
            fields: const [
              MarketField('email', 'Email người được mời'),
              MarketField(
                'message',
                'Lời nhắn (tùy chọn)',
                optional: true,
                multiline: true,
              ),
            ],
            summary: (_) => const UpdateNote('Vai trò ban đầu: Thành viên.'),
            submit: (values) async {
              final address = values['email'] ?? '';
              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
                throw const FormatException('Nhập địa chỉ email hợp lệ.');
              }
              await service.act('family.invite', {
                ...values,
                'role': 'member',
              }, owner: true);
              if (mounted) {
                showAppToast(
                  context,
                  service.demo
                      ? 'Đã ghi nhận lời mời trong dữ liệu demo.'
                      : 'Đã gửi email mời tham gia nhóm.',
                );
              }
            },
          )
        : UpdatePage(
            screen: widget.screen,
            detail: group.name,
            action: UpdateAction(
              'Sao chép mã mời',
              code.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (mounted) showAppToast(context, 'Đã sao chép mã mời.');
                    },
            ),
            children: [
              _inviteMode(),
              AppCard(
                color: context.colors.primarySoft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    const MarketSectionTitle('Mã mời gia đình'),
                    SelectableText(
                      code,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const Text(
                      'Người được mời nhập mã và chờ trưởng nhóm duyệt.',
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _rotate,
                child: const Text('Đổi mã mời'),
              ),
              if (_error case final message?)
                UpdateNote(message, warning: true),
            ],
          );
    return invite;
  }

  Future<void> _rotate() async {
    if (_busy || !await confirmMarket(context, 'Tạo mã mời mới cho nhóm?')) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await service.act('family.rotate', const {}, owner: true);
      if (mounted) ref.invalidate(marketProvider);
    } on Object catch (error) {
      if (mounted) setState(() => _error = updateError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _inviteMode() => MarketPills(
    labels: const ['Mã mời', 'Email'],
    selected: _email ? 1 : 0,
    onSelected: (value) => setState(() => _email = value == 1),
  );

  Widget _member() {
    final group = family;
    if (!owner || group == null) return _forbidden();
    final people = group.rows('members');
    final data = widget.data;
    final selected = _selectedMember ?? (data is String ? data : null);
    final person =
        people.where((row) => row.id == selected).firstOrNull ??
        people.where((row) => row.id != group.text('ownerId')).firstOrNull ??
        people.firstOrNull;
    final leader = person?.id == group.text('ownerId');
    return UpdatePage(
      screen: widget.screen,
      detail: group.name,
      action: UpdateAction(
        'Chuyển quyền trưởng nhóm',
        person == null || leader ? null : () => _transfer(person),
        busy: _busy,
      ),
      children: [
        DropdownButtonFormField<String>(
          initialValue: person?.id,
          decoration: const InputDecoration(labelText: 'Thành viên'),
          items: [
            for (final row in people)
              DropdownMenuItem(value: row.id, child: Text(row.name)),
          ],
          onChanged: _busy
              ? null
              : (id) => setState(() => _selectedMember = id),
        ),
        if (person != null) ...[
          HeroCard(
            title: leader ? 'Trưởng nhóm' : 'Thành viên',
            value: person.name,
          ),
          const MarketRow(
            title: 'Theo dõi danh sách và thực đơn',
            subtitle: 'Trưởng nhóm và thành viên',
            icon: Icons.check_circle_outline,
          ),
          const MarketRow(
            title: 'Ghi nhận thực phẩm trong tủ',
            subtitle: 'Trưởng nhóm và thành viên',
            icon: Icons.kitchen_outlined,
          ),
          const MarketRow(
            title: 'Mời và quản lý thành viên',
            subtitle: 'Trưởng nhóm',
            icon: Icons.manage_accounts_outlined,
          ),
          const MarketRow(
            title: 'Phân công và lưu thực đơn',
            subtitle: 'Trưởng nhóm',
            icon: Icons.lock_outline,
          ),
        ],
        if (_error case final message?) UpdateNote(message, warning: true),
      ],
    );
  }

  Future<void> _transfer(MarketRecord person) async {
    if (_busy ||
        !await confirmMarket(
          context,
          'Chuyển quyền trưởng nhóm cho ${person.name}?',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await service.act('family.transfer', {
        'memberId': person.id,
      }, owner: true);
      if (!mounted) return;
      ref.invalidate(marketProvider);
      showAppToast(context, 'Đã cập nhật trưởng nhóm.');
      context.go(AppRoutes.family);
    } on Object catch (error) {
      if (mounted) setState(() => _error = updateError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  (String, String) get _dates {
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    return switch (_period) {
      1 => (planDay(DateTime(today.year, today.month)), planDay(today)),
      2 when _range != null => (planDay(_range!.start), planDay(_range!.end)),
      _ => (planDay(monday), planDay(today)),
    };
  }

  bool _isWithin(String date) {
    final parsed = DateTime.tryParse(date)?.toLocal();
    if (parsed == null) return false;
    final day = planDay(parsed);
    return day.compareTo(_dates.$1) >= 0 && day.compareTo(_dates.$2) <= 0;
  }

  Widget _periodPicker() => MarketPills(
    labels: const ['Tuần này', 'Tháng này', 'Tùy chỉnh'],
    selected: _period,
    onSelected: (period) async {
      if (period != 2) {
        setState(() => _period = period);
        return;
      }
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: _range,
      );
      if (mounted && range != null) {
        setState(() {
          _period = 2;
          _range = range;
        });
      }
    },
  );

  List<MarketRecord> _purchases() {
    final lists = snapshot.rows('lists');
    final itemById = <String, MarketRecord>{
      for (final list in lists)
        for (final item in list.rows('items'))
          item.id: MarketRecord({
            ...item.json,
            'listId': list.id,
            'listName': list.name,
          }),
    };
    final history = snapshot.json['purchaseHistory'] is List
        ? [
            for (final purchase in snapshot.rows('purchaseHistory'))
              MarketRecord({
                ...?itemById[purchase.text('itemId')]?.json,
                ...purchase.json,
                'purchasedAt': purchase.text('date'),
              }),
          ]
        : itemById.values.where(updatePurchased).toList();
    return history.where((item) => _isWithin(item.text('purchasedAt'))).toList()
      ..sort((a, b) => b.text('purchasedAt').compareTo(a.text('purchasedAt')));
  }

  Widget _purchaseRow(MarketRecord item) => MarketRow(
    title: item.name.isEmpty ? 'Mặt hàng đã mua' : item.name,
    icon: Icons.receipt_outlined,
    subtitle:
        "${shownDate(item.text('purchasedAt'))}"
        "${item.text('unit').isEmpty ? '' : ' · ${updateAmount(item.number('quantity'))} ${item.text('unit')}'}"
        "${item.text('store').isEmpty ? '' : ' · ${item.text('store')}'}",
    trailing: Text(
      item.json['cost'] == null
          ? 'Chưa có giá'
          : updateMoney(item.number('cost')),
    ),
  );

  Widget _spending() {
    final provider = marketReportProvider(_dates);
    final all = _purchases();
    return UpdatePage(
      screen: widget.screen,
      detail: '${shownDate(_dates.$1)} – ${shownDate(_dates.$2)}',
      action: UpdateAction(
        'Xem lịch sử giao dịch',
        () => openUpdate(
          context,
          MarketUpdateScreen.s55,
          data: (listId: null, period: _period, range: _range),
        ),
      ),
      children: [
        _periodPicker(),
        AsyncValueView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          data: (report) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Expanded(
                child: MarketMetric(
                  label: 'Đã chi',
                  value: updateMoney(report.number('total')),
                ),
              ),
              Expanded(
                child: MarketMetric(
                  label: 'Chưa có giá',
                  value: "${report.number('missingPrices')} món",
                  highlight: true,
                ),
              ),
            ],
          ),
        ),
        if (all.isEmpty)
          const UpdateEmpty(
            'Chưa có giao dịch',
            'Giá mua thực tế sẽ xuất hiện sau khi được ghi nhận.',
            Icons.receipt_long_outlined,
          ),
        for (final item in all) _purchaseRow(item),
      ],
    );
  }

  Widget _transactions() {
    final selected = receiptFilter?.listId;
    final groups = <String, List<MarketRecord>>{};
    for (final item in _purchases()) {
      final id = item.text('listId');
      final group = id.isNotEmpty ? id : shownDate(item.text('purchasedAt'));
      if (selected == null || selected == group) {
        (groups[group] ??= []).add(item);
      }
    }
    String listName(List<MarketRecord> purchases) =>
        purchases.first.text('listName').isEmpty
        ? 'Giao dịch ngày ${shownDate(purchases.first.text('purchasedAt'))}'
        : purchases.first.text('listName');
    return UpdatePage(
      screen: widget.screen,
      detail: groups.isNotEmpty && selected != null
          ? listName(groups.values.first)
          : 'Chọn một lần đi chợ để xem chi tiết',
      children: [
        _periodPicker(),
        if (groups.isEmpty)
          const UpdateEmpty(
            'Chưa có giao dịch trong kỳ',
            'Chọn khoảng thời gian khác để xem các lần mua.',
            Icons.history,
          ),
        for (final group in groups.entries)
          if (selected == null)
            MarketRow(
              title: listName(group.value),
              subtitle: '${group.value.length} mặt hàng đã mua',
              icon: Icons.receipt_long_outlined,
              onTap: () => openUpdate(
                context,
                MarketUpdateScreen.s55,
                data: (listId: group.key, period: _period, range: _range),
              ),
            )
          else
            for (final item in group.value) _purchaseRow(item),
      ],
    );
  }

  Widget _usage() {
    final provider = marketReportProvider(_dates);
    final usage =
        snapshot
            .rows('usageHistory')
            .where((row) => _isWithin(row.text('date')))
            .toList()
          ..sort((a, b) => b.text('date').compareTo(a.text('date')));
    return UpdatePage(
      screen: widget.screen,
      detail: '${shownDate(_dates.$1)} – ${shownDate(_dates.$2)}',
      children: [
        _periodPicker(),
        AsyncValueView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          data: (report) => Row(
            spacing: AppSpacing.xs,
            children: [
              Expanded(
                child: MarketMetric(
                  label: 'Đã dùng',
                  value: "${report.number('usedCount')} lượt",
                ),
              ),
              Expanded(
                child: MarketMetric(
                  label: 'Đã bỏ đi',
                  value: "${report.number('wasteCount')} lượt",
                  highlight: true,
                ),
              ),
            ],
          ),
        ),
        if (usage.isEmpty)
          const UpdateEmpty(
            'Chưa có lịch sử chi tiết',
            'Các lượt đã dùng hoặc bỏ đi được ghi nhận sẽ hiện tại đây.',
            Icons.eco_outlined,
          ),
        for (final row in usage)
          MarketRow(
            title:
                "${row.name.isEmpty ? row.text('category') : row.name} · ${row.text('kind') == 'waste' ? 'Bỏ đi' : 'Đã dùng'}",
            subtitle:
                "${shownDate(row.text('date'))} · ${updateAmount(row.number('quantity'))} ${row.text('unit')}${row.text('reason').isEmpty ? '' : '\n${row.text('reason')}'}",
            icon: Icons.eco_outlined,
          ),
      ],
    );
  }

  Widget _forbidden() => UpdatePage(
    screen: MarketUpdateScreen.s67,
    action: UpdateAction('Về Khám phá', () => context.go(AppRoutes.home)),
    children: const [
      UpdateEmpty(
        'Bạn không có quyền truy cập',
        'Trưởng nhóm có thể mở chức năng quản lý của gia đình.',
        Icons.lock_outline,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => switch (widget.screen) {
    MarketUpdateScreen.s46 => _createGroup(),
    MarketUpdateScreen.s48 => _invite(),
    MarketUpdateScreen.s50 => _member(),
    MarketUpdateScreen.s54 => _spending(),
    MarketUpdateScreen.s55 => _transactions(),
    MarketUpdateScreen.s56 => _usage(),
    MarketUpdateScreen.s66 => UpdatePage(
      screen: widget.screen,
      action: UpdateAction(
        'Thử kết nối lại',
        _busy
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await service.snapshot();
                  if (!context.mounted) return;
                  ref.invalidate(marketProvider);
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.marketUpdates);
                  }
                } on Object catch (error) {
                  if (mounted) setState(() => _error = updateError(error));
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        busy: _busy,
      ),
      children: [
        const UpdateEmpty(
          'Mất kết nối',
          'Dữ liệu biểu mẫu chưa đồng bộ có thể khôi phục từ bản nháp trên thiết bị.',
          Icons.wifi_off,
        ),
        if (_error case final message?) UpdateNote(message, warning: true),
      ],
    ),
    MarketUpdateScreen.s67 => _forbidden(),
    _ => throw ArgumentError.value(widget.screen),
  };
}
