import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/outflow_palette.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class MonthOutflowChart extends ConsumerWidget {
  const MonthOutflowChart({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final slices = buildOutflowSlices(
      spend: summary.totalExpense,
      cardBills: summary.cardBillsPaidThisMonth,
      given: summary.lentOutThisMonth,
      debtPaid: summary.debtPaidThisMonth,
      invested: summary.investmentOutflow,
      goals: summary.sinkingOutflow,
    );
    if (slices.isEmpty) return const SizedBox.shrink();

    final total = slices.fold(0.0, (a, s) => a + s.amount);

    return CustomCard(
      onTap: () => _showDetail(context, money, slices, total),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Outflow',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                color: context.textSecondary,
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 132,
                height: 132,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 40,
                        startDegreeOffset: -90,
                        sections: [
                          for (var i = 0; i < slices.length; i++)
                            PieChartSectionData(
                              value: slices[i].amount,
                              color: slices[i].color,
                              radius: 26,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          money.format(total),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          'Total',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: context.textSecondary,
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    for (final slice in slices.take(6))
                      _LegendRow(
                        color: slice.color,
                        label: slice.label,
                        value: money.format(slice.amount),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (summary.categoryBreakdown.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              'Spend by category',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: context.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            ..._spendCategoryRows(context, money, summary),
          ],
        ],
      ),
    );
  }

  List<Widget> _spendCategoryRows(
    BuildContext context,
    CurrencyFormatter money,
    DashboardSummary summary,
  ) {
    final entries = summary.categoryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final spendTotal = summary.totalExpense;
    return entries.take(4).map((e) {
      final cat = AppCategories.findById(e.key);
      final color = Color(cat?.colorHex ?? 0xFF64748B);
      final pct = spendTotal > 0 ? e.value / spendTotal : 0.0;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                cat?.name ?? e.key,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Text(
              '${(pct * 100).round()}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(width: 10),
            Text(
              money.format(e.value),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Future<void> _showDetail(
    BuildContext context,
    CurrencyFormatter money,
    List<OutflowSlice> slices,
    double total,
  ) async {
    await AppDialogManager.showBottomSheet<void>(
      context,
      title: 'Outflow detail',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final slice in slices)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: slice.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        slice.label,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    Text(
                      money.format(slice.amount),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            if (summary.categoryBreakdown.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Spend categories',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ),
              const SizedBox(height: 4),
              ...() {
                final entries = summary.categoryBreakdown.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));
                return entries.map((e) {
                  final cat = AppCategories.findById(e.key);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            cat?.name ?? e.key,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          money.format(e.value),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  );
                });
              }(),
            ],
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total outflow',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Text(
                  money.format(total),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

