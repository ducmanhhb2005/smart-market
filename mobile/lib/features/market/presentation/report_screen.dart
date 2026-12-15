import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smart_market/app/router/routes.dart';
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
          null => 'Chưa có dữ liệu',
          0 => '0%',
          > 0 => '↑ $comparison%',
          _ => '↓ ${comparison.abs()}%',
        };
        return MarketPage(
          title: widget.consumption
              ? 'Thống kê tiêu thụ & lãng phí'
              : 'Báo cáo chi tiêu',
          subtitle: '${shownDate(dates.$1)} – ${shownDate(dates.$2)}',
          back: true,
          footer: AppButton(
            label: widget.consumption
                ? 'Xem lịch sử sử dụng'
                : 'Xem lịch sử giao dịch',
            onPressed: () => context.push(
              AppRoutes.marketUpdate(widget.consumption ? 'S56' : 'S55'),
            ),
          ),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Expanded(
                  child: MarketMetric(
                    label: widget.consumption ? 'Đã sử dụng' : 'Đã chi',
                    value: widget.consumption
                        ? "${report.number('usedCount')} lượt"
                        : _currency.format(total),
                  ),
                ),
                Expanded(
                  child: MarketMetric(
                    label: widget.consumption ? 'Đã bỏ đi' : 'So với kỳ trước',
                    value: widget.consumption
                        ? "${report.number('wasteCount')} lượt"
                        : comparisonText,
                    highlight: true,
                  ),
                ),
              ],
            ),
            const MarketSectionTitle('Theo danh mục'),
            if (rows.isEmpty)
              const MarketEmpty(
                title: 'Chưa có dữ liệu',
                detail:
                    'Chọn khoảng thời gian khác hoặc ghi nhận thêm giao dịch.',
                icon: Icons.bar_chart_outlined,
              ),
            for (final row in rows)
              if (widget.consumption)
                MarketRow(
                  title: row.text('category'),
                  icon: Icons.eco_outlined,
                  subtitle:
                      "Đã dùng ${row.number('used')} ${row.text('unit')} · Bỏ đi ${row.number('waste')} ${row.text('unit')}",
                )
              else
                _SpendingBar(
                  category: row.text('category'),
                  amount: _currency.format(row.number('total')),
                  share: total == 0 ? 0 : row.number('total') / total,
                ),
            if (!widget.consumption && missing > 0)
              AppCard(
                color: context.colors.warningSoft,
                child: Text('$missing mặt hàng chưa có giá mua trong báo cáo.'),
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

class _SpendingBar extends StatelessWidget {
  const _SpendingBar({
    required this.category,
    required this.amount,
    required this.share,
  });

  final String category;
  final String amount;
  final double share;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xxs,
      children: [
        Row(
          children: [
            Expanded(child: Text(category, style: text.titleSmall)),
            Text('${(share * 100).round()}%', style: text.labelMedium),
          ],
        ),
        LinearProgressIndicator(value: share),
        Text(amount, style: text.bodySmall),
      ],
    );
  }
}
