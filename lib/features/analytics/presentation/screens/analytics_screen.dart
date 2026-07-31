import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_colors.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final analytics = ref.watch(analyticsProvider);
    final month = ref.watch(selectedMonthProvider);
    final currencySymbol = ref.watch(currencySymbolProvider);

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
                const SizedBox(height: 4),
                Text(
                  'Where your money went · discipline for this month',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 20),
                _MoneyFlowCard(data: data, money: money),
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
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Where you spent',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Category share of lifestyle expenses',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.textSecondary,
                            ),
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
                                      ? 'Set monthly limits to track yourself'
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
                            onPressed: () => _showBudgetEditor(
                              context,
                              ref,
                              currencySymbol: currencySymbol,
                            ),
                            child: const Text('Set limits'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...data.discipline
                          .where((d) =>
                              d.limit != null || d.spent > 0)
                          .take(8)
                          .map(
                            (d) => _DisciplineRow(item: d, money: money),
                          ),
                      if (data.discipline.every(
                          (d) => d.limit == null && d.spent == 0))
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
                if (data.debtDue > 0 || data.debtPaid > 0)
                  CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Borrow / EMI / Finance',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _DebtLine(
                          label: 'Paid this month',
                          value: money.format(data.debtPaid),
                          color: context.outflowColor,
                        ),
                        _DebtLine(
                          label: 'Still due this month',
                          value: money.format(data.debtDue),
                          color: context.warningColor,
                        ),
                        _DebtLine(
                          label: 'Total outstanding',
                          value: money.format(data.borrowedOwed),
                          color: context.textPrimary,
                        ),
                      ],
                    ),
                  ),
                if (data.debtDue > 0 || data.debtPaid > 0)
                  const SizedBox(height: 16),
                CustomCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Money split',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 160,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: [
                                  data.income,
                                  data.expense,
                                  data.investmentOutflow,
                                  data.debtPaid,
                                ].reduce((a, b) => a > b ? a : b) *
                                    1.2 +
                                1,
                            barTouchData: BarTouchData(enabled: false),
                            titlesData: FlTitlesData(
                              show: true,
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final labels = [
                                      'Income',
                                      'Spend',
                                      'Invest',
                                      'Debt',
                                    ];
                                    final i = value.toInt();
                                    if (i < 0 || i >= labels.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        labels[i],
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              _bar(0, data.income, context.inflowColor),
                              _bar(1, data.expense, context.outflowColor),
                              _bar(2, data.investmentOutflow,
                                  context.portfolioColor),
                              _bar(3, data.debtPaid, context.warningColor),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _RecoveryCard(data: data),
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

  BarChartGroupData _bar(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 28,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ],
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

Future<void> _showBudgetEditor(
  BuildContext context,
  WidgetRef ref, {
  required String currencySymbol,
}) async {
  await AppDialogManager.showBottomSheet(
    context,
    title: 'Monthly category limits',
    child: _BudgetEditorSheet(currencySymbol: currencySymbol),
  );
}

class _BudgetEditorSheet extends ConsumerWidget {
  const _BudgetEditorSheet({required this.currencySymbol});

  final String currencySymbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(categoryBudgetsProvider).valueOrNull ?? [];
    final map = {for (final b in budgets) b.categoryId: b.monthlyLimit};

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Set a monthly ceiling for each spend category. Analytics will show if you stayed disciplined.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          ...AppCategories.expense.map((cat) {
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(cat.name),
              subtitle: Text(
                map[cat.id] != null
                    ? 'Limit: $currencySymbol${map[cat.id]!.toStringAsFixed(0)}'
                    : 'No limit set',
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => _editLimit(
                context,
                ref,
                categoryId: cat.id,
                categoryName: cat.name,
                currencySymbol: currencySymbol,
                current: map[cat.id],
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _editLimit(
    BuildContext context,
    WidgetRef ref, {
    required String categoryId,
    required String categoryName,
    required String currencySymbol,
    double? current,
  }) async {
    final controller = TextEditingController(
      text: current == null || current == 0
          ? ''
          : current.toStringAsFixed(0),
    );

    await AppDialogManager.showBottomSheet(
      context,
      title: '$categoryName limit',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: controller,
              variant: AppTextFieldVariant.amount,
              labelText: 'Monthly limit',
              prefixText: '$currencySymbol ',
              icon: AppIcons.target,
              autofocus: true,
            ),
            const SizedBox(height: 16),
            AnimatedButton(
              label: 'Save limit',
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());
                if (value == null || value < 0) {
                  await AppDialogManager.error(
                    context,
                    title: 'Invalid amount',
                  );
                  return;
                }
                final ok = await ref
                    .read(budgetControllerProvider)
                    .setLimit(categoryId, value);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (!ok) {
                  await AppDialogManager.error(context, title: 'Save failed');
                }
              },
            ),
            if (current != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final ok = await ref
                      .read(budgetControllerProvider)
                      .clearLimit(categoryId);
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  if (!ok) {
                    await AppDialogManager.error(
                      context,
                      title: 'Could not clear',
                    );
                  }
                },
                child: Text(
                  'Remove limit',
                  style: TextStyle(color: context.outflowColor),
                ),
              ),
            ],
          ],
        ),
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
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('This month’s money', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _DebtLine(
            label: 'Income',
            value: money.format(data.income),
            color: context.inflowColor,
          ),
          _DebtLine(
            label: 'Lifestyle spend',
            value: money.format(data.expense),
            color: context.outflowColor,
          ),
          _DebtLine(
            label: 'Invested',
            value: money.format(data.investmentOutflow),
            color: context.portfolioColor,
          ),
          _DebtLine(
            label: 'Debt / EMI paid',
            value: money.format(data.debtPaid),
            color: context.warningColor,
          ),
          _DebtLine(
            label: 'Sinking fund savings',
            value: money.format(data.sinkingOutflow),
            color: context.portfolioColor,
          ),
          const Divider(height: 20),
          _DebtLine(
            label: 'Left to use',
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
      BudgetDisciplineStatus.unset => 'No limit',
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
              value: item.limit == null
                  ? 0
                  : item.progress.clamp(0.0, 1.0),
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

class _DebtLine extends StatelessWidget {
  const _DebtLine({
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

class _ExpenseBreakdownHero extends ConsumerWidget {
  const _ExpenseBreakdownHero({required this.data});

  final AnalyticsData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final breakdown = data.categoryBreakdown;
    if (breakdown.isEmpty) {
      return Text(
        'No expense data yet. Add transactions to see where you spent.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.textSecondary,
            ),
      );
    }
    final total = breakdown.values.fold(0.0, (a, b) => a + b);
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(4).toList();

    return Row(
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 40,
                  sections: List.generate(top.length, (i) {
                    final cat = AppCategories.findById(top[i].key);
                    return PieChartSectionData(
                      value: top[i].value,
                      color: Color(
                        cat?.colorHex ?? AppColors.chartColors[i].toARGB32(),
                      ),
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
                    'Spent',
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
            children: top.map((e) {
              final cat = AppCategories.findById(e.key);
              final percent =
                  data.expense > 0 ? (e.value / data.expense) * 100 : 0.0;
              final color = Color(cat?.colorHex ?? 0xFF64748B);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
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
                Text('Lent money recovery',
                    style: Theme.of(context).textTheme.labelSmall),
                Text(
                  'Money coming back to you',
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
