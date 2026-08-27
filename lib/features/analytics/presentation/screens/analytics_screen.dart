import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_colors.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/outflow_palette.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final analytics = ref.watch(analyticsProvider);
    final month = ref.watch(selectedMonthProvider);

    return Scaffold(
      body: SafeArea(
        child: analytics.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Error: $e', textAlign: TextAlign.center),
            ),
          ),
          data: (data) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analytics',
                  style: Theme.of(context).textTheme.headlineMedium,
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 16),
                _OutflowOverviewCard(data: data, money: money),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        title: 'Available',
                        value: money.format(data.available),
                        icon: AppIcons.wallet,
                        tint: data.available >= 0
                            ? context.inflowColor
                            : context.outflowColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricTile(
                        title: 'You owe',
                        value: money.format(data.borrowedOwed),
                        icon: AppIcons.lend,
                        tint: context.warningColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _MoneyFlowCard(data: data, money: money),
                const SizedBox(height: 16),
                if (data.categoryBreakdown.isNotEmpty) ...[
                  CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spend by category',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        _SpendCategoryList(data: data, money: money),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Category discipline',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  data.trackedBudgetCount == 0
                                      ? 'Set budgets to track envelopes'
                                      : '${data.underBudgetCount} on track · ${data.overBudgetCount} over',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: context.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push('/budgets'),
                            child: const Text('Budgets'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...data.discipline
                          .where((d) => d.limit != null || d.spent > 0)
                          .take(8)
                          .map(
                            (d) => _DisciplineRow(item: d, money: money),
                          ),
                      if (data.discipline
                          .every((d) => d.limit == null && d.spent == 0))
                        Text(
                          'No spend or budgets yet for this month.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.textSecondary,
                                  ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (data.debtDue > 0 || data.debtPaid > 0) ...[
                  CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Borrow / EMI / Finance',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _FlowLine(
                          label: 'Paid this month',
                          value: money.format(data.debtPaid),
                          color: AppColors.outflowDebt,
                        ),
                        _FlowLine(
                          label: 'Still due this month',
                          value: money.format(data.debtDue),
                          color: context.warningColor,
                        ),
                        _FlowLine(
                          label: 'Total outstanding',
                          value: money.format(data.borrowedOwed),
                          color: context.textPrimary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _RecoveryCard(data: data),
                const SizedBox(height: 16),
                const _ReportsEntryCard(),
                const SizedBox(height: 8),
                Text(
                  'Showing ${_monthLabel(month)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }
}

class _OutflowOverviewCard extends StatelessWidget {
  const _OutflowOverviewCard({required this.data, required this.money});

  final AnalyticsData data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final slices = buildOutflowSlices(
      spend: data.expense,
      cardBills: data.cardBills,
      given: data.lentOut,
      debtPaid: data.debtPaid,
      invested: data.investmentOutflow,
      goals: data.sinkingOutflow,
    );
    final total = data.totalOutflow;

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Outflow', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          if (slices.isEmpty)
            Text(
              'No outflow yet this month.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            )
          else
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
                            for (final slice in slices)
                              PieChartSectionData(
                                value: slice.amount,
                                color: slice.color,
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
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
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
                      for (final slice in slices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: slice.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  slice.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                money.format(slice.amount),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MoneyFlowCard extends StatelessWidget {
  const _MoneyFlowCard({required this.data, required this.money});

  final AnalyticsData data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final lines = <(String, String, Color)>[
      ('Income', money.format(data.income), context.inflowColor),
      if (data.expense > 0.009)
        ('Spend', money.format(data.expense), AppColors.outflowSpend),
      if (data.cardBills > 0.009)
        (
          'Card bills',
          money.format(data.cardBills),
          AppColors.outflowCardBills
        ),
      if (data.lentOut > 0.009)
        ('Given', money.format(data.lentOut), AppColors.outflowGiven),
      if (data.debtPaid > 0.009)
        ('Debt paid', money.format(data.debtPaid), AppColors.outflowDebt),
      if (data.investmentOutflow > 0.009)
        (
          'Invested',
          money.format(data.investmentOutflow),
          AppColors.outflowInvested
        ),
      if (data.sinkingOutflow > 0.009)
        ('Goals', money.format(data.sinkingOutflow), AppColors.outflowGoals),
    ];

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('This month', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final line in lines)
            _FlowLine(label: line.$1, value: line.$2, color: line.$3),
          const Divider(height: 20),
          _FlowLine(
            label: 'Available',
            value: money.format(data.available),
            color: data.available >= 0
                ? context.inflowColor
                : context.outflowColor,
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _SpendCategoryList extends StatelessWidget {
  const _SpendCategoryList({required this.data, required this.money});

  final AnalyticsData data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final entries = data.categoryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final spendTotal = data.expense;

    return Column(
      children: entries.map((e) {
        final cat = AppCategories.findById(e.key);
        final color = Color(cat?.colorHex ?? 0xFF64748B);
        final pct = spendTotal > 0 ? e.value / spendTotal : 0.0;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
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
                  style: Theme.of(context).textTheme.bodyMedium,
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
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _DisciplineRow extends StatelessWidget {
  const _DisciplineRow({required this.item, required this.money});

  final CategoryDiscipline item;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final cat = AppCategories.findById(item.categoryId);
    final color = Color(cat?.colorHex ?? 0xFF64748B);
    final statusColor = switch (item.status) {
      BudgetDisciplineStatus.over => context.outflowColor,
      BudgetDisciplineStatus.near => context.warningColor,
      BudgetDisciplineStatus.under => context.inflowColor,
      BudgetDisciplineStatus.unset => context.textSecondary,
    };
    final statusLabel = switch (item.status) {
      BudgetDisciplineStatus.over => 'Over',
      BudgetDisciplineStatus.near => 'Near limit',
      BudgetDisciplineStatus.under => 'On track',
      BudgetDisciplineStatus.unset => 'No plan',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  cat?.name ?? item.categoryId,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                statusLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: item.limit == null ? 0 : item.progress.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.12),
              color: statusColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.limit == null
                ? 'Spent ${money.format(item.spent)}'
                : '${money.format(item.spent)} of ${money.format(item.limit!)}'
                    '${item.isOver ? ' · over by ${money.format(item.spent - item.limit!)}' : ''}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _FlowLine extends StatelessWidget {
  const _FlowLine({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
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

  final AnalyticsData data;

  @override
  Widget build(BuildContext context) {
    if (data.lentTotal <= 0) return const SizedBox.shrink();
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
                Text(
                  'Lent recovery',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                Text(
                  'Money coming back',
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

class _ReportsEntryCard extends StatelessWidget {
  const _ReportsEntryCard();

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      onTap: () => context.push('/reports'),
      radius: 20,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.portfolioColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(AppIcons.receipt, color: context.portfolioColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statement & audit',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bank-style statement and month-end PDF',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          Icon(AppIcons.chevronRight, color: context.textSecondary),
        ],
      ),
    );
  }
}
