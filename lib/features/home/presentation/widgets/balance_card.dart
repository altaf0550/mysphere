import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';

class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(balanceVisibleProvider);
    final money = ref.watch(currencyFormatterProvider);
    final copy = ref.watch(appCopyProvider);
    final cadence = ref.watch(incomeCadenceProvider);
    final available = summary.available;
    final isNegative = available < 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showBreakdown(context, money, copy, cadence),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                isNegative ? context.outflowColor : context.inflowColor,
                (isNegative ? context.outflowColor : context.inflowColor)
                    .withValues(alpha: 0.82),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: (isNegative ? context.outflowColor : context.inflowColor)
                    .withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    copy.available,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: () =>
                        ref.read(balanceVisibleProvider.notifier).state =
                            !visible,
                    icon: Icon(
                      visible ? AppIcons.eye : AppIcons.eyeOff,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 20,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                visible ? money.format(available) : '••••••',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _Metric(
                      label: cadence.balanceIncomeLabel,
                      value: visible
                          ? money.format(summary.totalIncome)
                          : '••••••',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: _Metric(
                        label: copy.outflow,
                        value: visible
                            ? money.format(summary.totalOutflow)
                            : '••••••',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.06);
  }

  Future<void> _showBreakdown(
    BuildContext context,
    CurrencyFormatter money,
    AppCopy copy,
    IncomeCadence cadence,
  ) async {
    await AppDialogManager.showBottomSheet<void>(
      context,
      title: copy.thisMonth,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BreakdownLine(
              label: cadence.salaryBreakdownLabel,
              value: money.format(summary.salaryIncome),
            ),
            _BreakdownLine(
              label: 'Received',
              value: money.format(summary.lentReceivedThisMonth),
            ),
            if (summary.otherIncome > 0)
              _BreakdownLine(
                label: 'Other income',
                value: money.format(summary.otherIncome),
              ),
            _BreakdownLine(
              label: cadence.balanceIncomeLabel,
              value: money.format(summary.totalIncome),
              emphasize: true,
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _BreakdownLine(
              label: 'Spend',
              value: money.format(summary.totalExpense),
            ),
            _BreakdownLine(
              label: 'Card bills',
              value: money.format(summary.cardBillsPaidThisMonth),
            ),
            _BreakdownLine(
              label: 'Given',
              value: money.format(summary.lentOutThisMonth),
            ),
            _BreakdownLine(
              label: 'Debt paid',
              value: money.format(summary.debtPaidThisMonth),
            ),
            _BreakdownLine(
              label: 'Invested',
              value: money.format(summary.investmentOutflow),
            ),
            _BreakdownLine(
              label: 'Goals',
              value: money.format(summary.sinkingOutflow),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _BreakdownLine(
              label: copy.available,
              value: money.format(summary.available),
              emphasize: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BreakdownLine extends StatelessWidget {
  const _BreakdownLine({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
                color: emphasize ? context.textPrimary : context.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: emphasize ? context.textPrimary : context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
