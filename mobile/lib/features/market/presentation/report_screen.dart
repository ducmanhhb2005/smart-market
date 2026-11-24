import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/ui/ui.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, this.consumption = false});
  final bool consumption;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  int _period = 0;
  DateTimeRange? _custom;
  final _currency = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  (String, String) _dates() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    if (_period == 2 && _custom != null) {
      return (marketDate(_custom!.start), marketDate(_custom!.end));
    }
    return (
      marketDate(_period == 1 ? DateTime(now.year, now.month) : monday),
      marketDate(now),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates();
    final provider = marketReportProvider(dates);
    return AsyncValueView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (report) {
        final total = report.number('total');
        final missing = report.number('missingPrices');
        final rows = report.rows(
          widget.consumption ? 'consumption' : 'spending',
        );
        final comparison = report.json['comparison'] as num?;
        final comparisonText = switch (comparison) {
          null => null,
          0 => 'Bằng kỳ trước',
          > 0 => 'Tăng $comparison% so với kỳ trước',
          _ => 'Giảm ${comparison.abs()}% so với kỳ trước',
        };
        final chartColors = [
          context.colors.primary,
          context.colors.warning,
          const Color(0xff82b4c7),
          const Color(0xffe9a39a),
        ];
        return MarketPage(
          title: widget.consumption
              ? 'Thống kê tiêu thụ & lãng phí'
              : 'Báo cáo chi tiêu',
          subtitle: '${shownDate(dates.$1)} – ${shownDate(dates.$2)}',
          back: true,
          onRefresh: () async {
            ref.invalidate(provider);
            try {
              await ref.read(provider.future);
            } on Object {
              // The provider displays its error and retry control.
            }
          },
          children: [
            MarketPills(
              labels: const ['Tuần này', 'Tháng này', 'Tùy chỉnh'],
              selected: _period,
              onSelected: (value) async {
                if (value != 2) {
                  setState(() => _period = value);
                  return;
                }
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  initialDateRange: _custom,
                );
                if (range != null && context.mounted && mounted) {
                  setState(() {
                    _custom = range;
                    _period = 2;
                  });
                }
              },
            ),
            if (widget.consumption)
              HeroCard(
                title: 'Lượng thực phẩm đã sử dụng',
                value: "${report.number('usedCount')} lượt",
                caption:
                    "${report.number('wasteCount')} lượt bỏ đi được ghi nhận",
              )
            else
              HeroCard(
                title: 'Tổng chi tiêu',
                value: _currency.format(total),
                caption:
                    comparisonText ??
                    (missing == 0
                        ? 'Theo các giao dịch đã ghi nhận'
                        : '$missing mặt hàng chưa nhập giá mua'),
              ),
            Text(
              widget.consumption ? 'Chi tiết theo loại' : 'Phân bổ chi tiêu',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (rows.isEmpty)
              const MarketEmpty(
                title: 'Chưa có dữ liệu',
                detail:
                    'Chọn khoảng thời gian khác hoặc ghi nhận thêm giao dịch.',
                icon: Icons.bar_chart_outlined,
              ),
            if (!widget.consumption && total > 0)
              ClipRRect(
                borderRadius: AppRadius.pillBorder,
                child: Row(
                  children: [
                    for (final (index, row) in rows.indexed)
                      if (row.number('total') > 0)
                        Expanded(
                          flex: (row.number('total') / total * 1000)
                              .round()
                              .clamp(1, 1000),
                          child: ColoredBox(
                            color: chartColors[index % chartColors.length],
                            child: const SizedBox(height: 13),
                          ),
                        ),
                  ],
                ),
              ),
            for (final (index, row) in rows.indexed)
              MarketRow(
                title: row.text('category'),
                icon: widget.consumption
                    ? Icons.eco_outlined
                    : Icons.payments_outlined,
                lead: widget.consumption
                    ? null
                    : Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: chartColors[index % chartColors.length],
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                subtitle: widget.consumption
                    ? "Đã dùng ${row.number('used')} ${row.text('unit')} · Bỏ đi ${row.number('waste')} ${row.text('unit')}"
                    : _currency.format(row.number('total')),
                trailing: widget.consumption || total == 0
                    ? null
                    : Text("${(row.number('total') / total * 100).round()}%"),
              ),
            if (!widget.consumption && comparisonText != null)
              AppCard(
                color: context.colors.primarySoft,
                child: Text('Chi tiêu ${comparisonText.toLowerCase()}.'),
              ),
            if (widget.consumption)
              AppCard(
                color: context.colors.primarySoft,
                child: const Text(
                  'Thống kê bỏ đi chỉ tính các lượt đã được ghi nhận.',
                ),
              ),
          ],
        );
      },
    );
  }
}
