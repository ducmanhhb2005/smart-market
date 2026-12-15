import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/market_planning.dart';
import 'package:smart_market/features/market/market_update_service.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/ui/ui.dart';

class FridgeUpdates extends ConsumerStatefulWidget {
  const FridgeUpdates({
    super.key,
    required this.screen,
    required this.snapshot,
    this.data,
  });

  final MarketUpdateScreen screen;
  final MarketRecord snapshot;
  final Object? data;

  @override
  ConsumerState<FridgeUpdates> createState() => _FridgeUpdatesState();
}

class _FridgeUpdatesState extends ConsumerState<FridgeUpdates> {
  static const _locations = [
    MarketChoice('chilled', 'Ngăn mát'),
    MarketChoice('frozen', 'Ngăn đông'),
    MarketChoice('shelf', 'Kệ ngoài'),
  ];
  final _selected = <String>{};
  late String? _listId = widget.data is String ? widget.data as String : null;

  MarketRecord get snapshot => widget.snapshot;
  MarketUpdateService get service => ref.read(marketUpdateServiceProvider);
  String get _today => planDay(DateTime.now());
  String get _scope =>
      "${snapshot.text('userId')}-${snapshot.child('family')?.id ?? ''}";
  List<MarketRecord> get _items => snapshot.rows('fridge');
  List<MarketRecord> get _lists => snapshot.rows('lists');

  void _refresh(String message) {
    ref.invalidate(marketProvider);
    ref.invalidate(marketReportProvider);
    showAppToast(context, message);
  }

  Widget _addFood() {
    final routeData = widget.data;
    final queue = routeData is List<MarketRecord>
        ? routeData
        : const <MarketRecord>[];
    final purchase = queue.firstOrNull;
    final item = routeData is String
        ? _items.where((row) => row.id == routeData).firstOrNull
        : null;
    final source = purchase ?? item;
    final units = catalogChoices(snapshot, 'unit');
    return UpdateForm(
      screen: widget.screen,
      label: 'Lưu vào tủ lạnh',
      detail: purchase == null
          ? 'Ghi nhận ngày nhập và hạn sử dụng'
          : 'Đã mua · ${purchase.name} · Còn ${queue.length} mục cần nhập',
      draftId: '$_scope-${source?.id ?? 'new'}',
      fields: [
        MarketField('name', 'Tên thực phẩm', initial: source?.name ?? ''),
        MarketField(
          'quantity',
          'Số lượng nhập',
          initial: source == null
              ? ''
              : updateAmount(source.number('quantity')),
          kind: MarketFieldKind.number,
        ),
        MarketField(
          'unit',
          'Đơn vị tính',
          initial: source?.text('unit') ?? '',
          kind: MarketFieldKind.select,
          options: [
            ...units,
            if (source != null &&
                !units.any((unit) => unit.value == source.text('unit')))
              MarketChoice(source.text('unit'), source.text('unit')),
          ],
        ),
        MarketField(
          'category',
          'Danh mục',
          initial: source?.text('category') ?? '',
          kind: MarketFieldKind.select,
          options: catalogChoices(snapshot, 'category'),
          optional: true,
        ),
        MarketField(
          'location',
          'Ngăn bảo quản',
          initial: item?.text('location') ?? 'chilled',
          kind: MarketFieldKind.select,
          options: _locations,
        ),
        MarketField(
          'storedOn',
          'Ngày nhập',
          initial: item?.text('storedOn') ?? _today,
          kind: MarketFieldKind.date,
        ),
        MarketField(
          'expiresOn',
          'Hạn sử dụng',
          initial: item?.text('expiresOn') ?? '',
          kind: MarketFieldKind.date,
        ),
        MarketField(
          'reminderDays',
          'Nhắc trước số ngày',
          initial: item?.json['reminderDays']?.toString() ?? '',
          kind: MarketFieldKind.number,
          optional: true,
        ),
      ],
      summary: (_) => const UpdateNote(
        'Xác nhận hạn sử dụng trên nhãn thực phẩm hoặc theo cách bảo quản.',
      ),
      submit: (values) async {
        final quantity = updateNumber(values['quantity'] ?? '');
        final expires = values['expiresOn'] ?? '';
        final stored = values['storedOn'] ?? '';
        final reminder = int.tryParse(values['reminderDays'] ?? '');
        if (quantity == null || quantity < .001) {
          throw const FormatException('Nhập lượng nhập kho lớn hơn 0.');
        }
        if (expires.compareTo(stored) < 0) {
          throw const FormatException('Hạn sử dụng phải từ ngày nhập trở đi.');
        }
        if (values['reminderDays']?.isNotEmpty == true) {
          if (reminder == null || reminder < 1 || reminder > 30) {
            throw const FormatException('Nhập số ngày nhắc từ 1 đến 30.');
          }
        }
        await service.act('fridge.save', {
          ...values,
          'id': item?.id,
          'quantity': quantity,
          'category': values['category']?.isNotEmpty == true
              ? values['category']
              : 'Khác',
          'reminderDays': reminder,
          if (purchase != null) 'sourcePurchaseId': purchase.id,
        });
        if (!mounted) return;
        _refresh('Đã nhập thực phẩm vào tủ.');
        if (queue.length > 1) {
          openUpdate(
            context,
            MarketUpdateScreen.s26,
            data: queue.skip(1).toList(),
          );
        } else {
          openUpdate(context, MarketUpdateScreen.s31);
        }
      },
    );
  }

  Widget _consume() {
    final data = widget.data;
    final item = data is String
        ? _items.where((row) => row.id == data).firstOrNull
        : null;
    if (_items.isEmpty) {
      return UpdatePage(
        screen: widget.screen,
        children: const [
          UpdateEmpty(
            'Tủ lạnh đang trống',
            'Nhập thực phẩm trước khi ghi nhận sử dụng.',
            Icons.kitchen_outlined,
          ),
        ],
      );
    }
    return UpdateForm(
      screen: widget.screen,
      label: 'Xác nhận ghi nhận',
      draftId: '$_scope-${item?.id ?? 'all'}',
      fields: [
        MarketField(
          'id',
          'Thực phẩm',
          initial: item?.id ?? '',
          kind: MarketFieldKind.select,
          options: [
            for (final row in _items)
              MarketChoice(
                row.id,
                "${row.name} · ${updateAmount(row.number('quantity'))} ${row.text('unit')}",
              ),
          ],
        ),
        const MarketField(
          'kind',
          'Loại thao tác',
          initial: 'used',
          kind: MarketFieldKind.select,
          options: [
            MarketChoice('used', 'Đã sử dụng'),
            MarketChoice('waste', 'Bỏ đi'),
          ],
        ),
        MarketField(
          'quantity',
          'Số lượng',
          initial: item == null ? '' : updateAmount(item.number('quantity')),
          kind: MarketFieldKind.number,
        ),
        ...[
          MarketField(
            'date',
            'Ngày ghi nhận',
            initial: _today,
            kind: MarketFieldKind.date,
          ),
          const MarketField(
            'reason',
            'Lý do (khi bỏ đi)',
            optional: true,
            multiline: true,
          ),
        ],
      ],
      summary: (_) => const UpdateNote(
        'Báo cáo lãng phí chỉ tính những lần bạn ghi nhận bỏ đi.',
      ),
      submit: (values) async {
        final fresh = await service.snapshot();
        final row = fresh
            .rows('fridge')
            .where((row) => row.id == values['id'])
            .firstOrNull;
        final quantity = updateNumber(values['quantity'] ?? '');
        if (row == null ||
            quantity == null ||
            quantity < .001 ||
            quantity > row.number('quantity')) {
          throw const FormatException(
            'Số lượng phải lớn hơn 0 và không vượt quá lượng còn trong tủ.',
          );
        }
        final reason = values['reason'] ?? '';
        final date = values['date'] ?? _today;
        if (values['kind'] == 'waste' && reason.isEmpty) {
          throw const FormatException('Nhập lý do bỏ thực phẩm.');
        }
        if (date.compareTo(_today) > 0 ||
            date.compareTo(row.text('storedOn')) < 0) {
          throw const FormatException(
            'Ngày ghi nhận phải từ ngày nhập đến hôm nay.',
          );
        }
        await service.act('fridge.consume', {
          ...values,
          'quantity': quantity,
          'date': date,
        });
        if (!mounted) return;
        _refresh('Đã ghi nhận sử dụng thực phẩm.');
        openUpdate(context, MarketUpdateScreen.s56);
      },
    );
  }

  Widget _imports() {
    final queue = snapshot.json['importedPurchases'] as List<Object?>? ?? [];
    final items = [
      for (final list in _lists)
        if (_listId == null || list.id == _listId)
          for (final item in list.rows('items'))
            if (updatePurchased(item) && !queue.contains(item.id)) item,
    ];
    final selection = items
        .where((item) => _selected.contains(item.id))
        .toList();
    return UpdatePage(
      screen: widget.screen,
      detail: 'Chọn thực phẩm rồi xác nhận thông tin để nhập từng món',
      action: UpdateAction(
        'Tiếp tục nhập ${selection.length} món',
        selection.isEmpty
            ? null
            : () =>
                  openUpdate(context, MarketUpdateScreen.s26, data: selection),
      ),
      children: [
        DropdownButtonFormField<String>(
          initialValue: _listId ?? '',
          decoration: const InputDecoration(labelText: 'Nguồn mua'),
          items: [
            const DropdownMenuItem(value: '', child: Text('Tất cả danh sách')),
            for (final list in _lists)
              DropdownMenuItem(value: list.id, child: Text(list.name)),
          ],
          onChanged: (value) => setState(() {
            _listId = value == '' ? null : value;
            _selected.clear();
          }),
        ),
        if (items.isEmpty)
          const UpdateEmpty(
            'Chưa có hàng chờ nhập',
            'Mặt hàng được ghi nhận đã mua sẽ xuất hiện ở đây.',
            Icons.inventory_2_outlined,
          ),
        for (final item in items)
          AppCard(
            padding: EdgeInsets.zero,
            child: CheckboxListTile(
              title: Text(item.name),
              subtitle: Text(
                "${updateAmount(item.number('quantity'))} ${item.text('unit')} · ${shownDate(item.text('purchasedAt'))}",
              ),
              value: _selected.contains(item.id),
              onChanged: (value) => setState(() {
                if (value == true) {
                  _selected.add(item.id);
                } else {
                  _selected.remove(item.id);
                }
              }),
            ),
          ),
      ],
    );
  }

  Widget _expiry() {
    final now = DateTime.now();
    final settings = snapshot.child('settings');
    final defaultDays = settings?.number('reminderDays').toInt() ?? 3;
    final items =
        _items.where((item) {
          if (item.text('expiresOn').isEmpty) return false;
          final threshold =
              (item.json['reminderDays'] as num?)?.toInt() ?? defaultDays;
          return item
                  .text('expiresOn')
                  .compareTo(
                    planDay(DateTime(now.year, now.month, now.day + threshold)),
                  ) <=
              0;
        }).toList()..sort(
          (a, b) => a.text('expiresOn').compareTo(b.text('expiresOn')),
        );
    return UpdatePage(
      screen: widget.screen,
      detail: 'Chạm thực phẩm để chỉnh thời gian nhắc',
      action: UpdateAction(
        'Gợi ý món từ thực phẩm trong tủ',
        () => openUpdate(context, MarketUpdateScreen.n68),
      ),
      children: [
        MarketMetric(
          label: 'Cần kiểm tra hạn dùng',
          value: '${items.length} món',
          highlight: true,
        ),
        if (items.isEmpty)
          const UpdateEmpty(
            'Chưa có thực phẩm gần hạn',
            'Các thực phẩm trong thời gian nhắc sẽ hiện ở đây.',
            Icons.event_available_outlined,
          ),
        for (final item in items)
          MarketRow(
            title: item.name,
            subtitle:
                "Hạn dùng ${shownDate(item.text('expiresOn'))} · Nhắc trước ${item.json['reminderDays'] ?? defaultDays} ngày",
            icon: Icons.event_outlined,
            lead: UpdateFoodPhoto(item.name),
            trailing: item.text('expiresOn').compareTo(_today) < 0
                ? const Text('Quá hạn')
                : null,
            onTap: () =>
                openUpdate(context, MarketUpdateScreen.s26, data: item.id),
          ),
        TextButton(
          onPressed: () => openUpdate(context, MarketUpdateScreen.s29),
          child: const Text('Ghi nhận đã dùng hoặc bỏ đi'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.screen) {
    MarketUpdateScreen.s26 => _addFood(),
    MarketUpdateScreen.s29 => _consume(),
    MarketUpdateScreen.s30 => _imports(),
    MarketUpdateScreen.s31 => _expiry(),
    _ => throw ArgumentError.value(widget.screen),
  };
}
