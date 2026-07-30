import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_colors.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/analytics/presentation/providers/analytics_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final analytics = ref.watch(analyticsProvider);

    return Scaffold(
      body: SafeArea(
        child: analytics.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (data) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analytics',
                  style: Theme.of(context).textTheme.headlineMedium,
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 4),
                Text(
                  'Track income, expenses, and recovery progress.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Income',
                        value: money.format(data.income),
                        icon: AppIcons.arrowUpRight,
                        tint: context.inflowColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricTile(
                        title: 'Expense',
                        value: money.format(data.expense),
                        icon: AppIcons.trendingDown,
                        tint: context.outflowColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Expense Breakdown',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      _ExpenseBreakdownHero(data: data),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cashflow Trend',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 180,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: [data.income, data.expense]
                                    .reduce((a, b) => a > b ? a : b) *
                                1.2 +
                                1,
                            barTouchData: BarTouchData(enabled: false),
                            titlesData: const FlTitlesData(show: false),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              BarChartGroupData(x: 0, barRods: [
                                BarChartRodData(
                                  toY: data.income,
                                  color: context.inflowColor,
                                  width: 40,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                  ),
                                ),
                              ]),
                              BarChartGroupData(x: 1, barRods: [
                                BarChartRodData(
                                  toY: data.expense,
                                  color: context.outflowColor,
                                  width: 40,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8),
                                  ),
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _LegendDot(color: context.inflowColor, label: 'Income'),
                          _LegendDot(color: context.outflowColor, label: 'Expense'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Top Expense',
                        value: _topCategoryName(data.categoryBreakdown),
                        icon: AppIcons.home,
                        tint: context.inflowColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricTile(
                        title: 'Savings Rate',
                        value:
                            '${data.income > 0 ? (((data.income - data.expense) / data.income) * 100).clamp(0, 100).toStringAsFixed(1) : '0'}%',
                        icon: AppIcons.arrowUpRight,
                        tint: context.portfolioColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _RecoveryCard(data: data),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _topCategoryName(Map<String, double> breakdown) {
  if (breakdown.isEmpty) return 'No data';
  final sorted = breakdown.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return AppCategories.findById(sorted.first.key)?.name ?? sorted.first.key;
}

class _ExpenseBreakdownHero extends ConsumerWidget {
  const _ExpenseBreakdownHero({required this.data});

  final dynamic data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final breakdown = data.categoryBreakdown as Map<String, double>;
    if (breakdown.isEmpty) {
      return Text(
        'No expense data yet.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.textSecondary,
            ),
      );
    }
    final total = breakdown.values.fold(0.0, (a, b) => a + b);
    final entries = breakdown.entries.take(4).toList();
    return Row(
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 42,
                  sections: List.generate(entries.length, (i) {
                    final cat = AppCategories.findById(entries[i].key);
                    return PieChartSectionData(
                      value: entries[i].value,
                      color: Color(cat?.colorHex ?? AppColors.chartColors[i].toARGB32()),
                      radius: 14,
                      showTitle: false,
                    );
                  }),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    money.format(total, compact: true),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Total',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: entries.map((e) {
              final cat = AppCategories.findById(e.key);
              final percent = data.expense > 0 ? (e.value / data.expense) * 100 : 0.0;
              final color = Color(cat?.colorHex ?? 0xFF64748B);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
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
                      '${percent.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(value, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: tint),
          ),
        ],
      ),
    );
  }
}

class _RecoveryCard extends StatelessWidget {
  const _RecoveryCard({required this.data});

  final dynamic data;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: data.lentRecoveryPercent,
                  strokeWidth: 5,
                  backgroundColor: context.inflowColor.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation(context.inflowColor),
                ),
                Text(
                  '${(data.lentRecoveryPercent * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.inflowColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lent Money', style: Theme.of(context).textTheme.labelSmall),
                Text(
                  'Recovery',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color? color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (color != null) ...[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
