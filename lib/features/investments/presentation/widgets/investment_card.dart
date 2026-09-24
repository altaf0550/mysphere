import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';

class InvestmentCard extends ConsumerWidget {
  const InvestmentCard({
    super.key,
    required this.investment,
    this.onTap,
    this.onUpdateValue,
  });

  final Investment investment;
  final VoidCallback? onTap;
  final VoidCallback? onUpdateValue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = investment.isSavings
        ? context.portfolioColor
        : (investment.isProfit ? context.inflowColor : context.outflowColor);
    final money = ref.watch(currencyFormatterProvider);
    final icon = switch (investment.type) {
      InvestmentType.mutualFund => Icons.pie_chart_outline,
      InvestmentType.stock => Icons.show_chart,
      InvestmentType.chitFund => Icons.groups_outlined,
      InvestmentType.savings => switch (investment.savingsPlace) {
        SavingsPlace.cash => Icons.payments_outlined,
        SavingsPlace.bank || null => Icons.account_balance_outlined,
      },
    };
    final typeLine = investment.isSavings
        ? [
            'Savings',
            if (investment.savingsPlace != null)
              savingsPlaceShortLabel(investment.savingsPlace!),
          ].join(' · ')
        : [
            investmentTypeLabel(investment.type),
            investmentPlanLabelFor(
              type: investment.type,
              plan: investment.plan,
            ),
          ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          investment.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          typeLine,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        money.format(investment.currentValue),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (!investment.isSavings)
                        Text(
                          '${investment.isProfit ? '+' : ''}${investment.gainLossPercent.toStringAsFixed(1)}%',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Metric(
                    label: investment.isSavings ? 'Saved' : 'Invested',
                    value: money.format(investment.totalInvested),
                  ),
                  if (!investment.isSavings) ...[
                    const SizedBox(width: 24),
                    if (investment.plan == InvestmentPlan.sip) ...[
                      _Metric(
                        label: investment.hasPaymentInMonth(DateTime.now())
                            ? 'Paid this month'
                            : (investment.isSipLive
                                  ? 'Monthly SIP'
                                  : 'SIP Stopped'),
                        value: money.format(
                          investment.hasPaymentInMonth(DateTime.now())
                              ? investment.sipPaidInMonth(DateTime.now())
                              : (investment.currentSipAmount ?? 0),
                        ),
                      ),
                      const SizedBox(width: 24),
                    ],
                    _Metric(
                      label: 'Gain/Loss',
                      value: money.format(investment.gainLoss),
                      color: color,
                    ),
                  ],
                  const Spacer(),
                  Text(
                    investment.plan == InvestmentPlan.sip
                        ? investment.sipPayDay != null
                              ? 'Pay day ${investment.sipPayDay}'
                              : '${investment.isSavings ? 'Since' : 'SIP'} ${AppDateUtils.dayMonth(investment.sipStartDate ?? investment.lastUpdated)}'
                        : '${investment.isSavings ? 'Saved' : 'Invested'} ${AppDateUtils.dayMonth(investment.investedDate ?? investment.lastUpdated)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
              if (onUpdateValue != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onUpdateValue,
                    child: Text(
                      investment.plan == InvestmentPlan.sip
                          ? (investment.hasPaymentInMonth(DateTime.now())
                                ? (investment.isSavings
                                      ? 'Update deposit'
                                      : 'Update SIP')
                                : (investment.isSavings
                                      ? 'Record deposit'
                                      : 'Record SIP'))
                          : (investment.isSavings ? 'Add money' : 'Update'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
