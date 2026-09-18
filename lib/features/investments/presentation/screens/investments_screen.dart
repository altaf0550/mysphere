import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_colors.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_sheet.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/investments/presentation/widgets/investment_card.dart';

class InvestmentsScreen extends ConsumerWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AppAsyncView<PortfolioSummary>(
          value: portfolio,
          errorTitle: 'Could not load your portfolio',
          onRetry: () => ref.invalidate(portfolioSummaryProvider),
          isEmpty: (summary) => summary.investments.isEmpty,
          empty: AppEmptyState(
            icon: AppIcons.portfolio,
            title: 'No investments tracked',
            message:
                'Add mutual funds, stocks, or chit funds to track your portfolio.',
            actionLabel: 'Add investment',
            actionIcon: AppIcons.add,
            onAction: () => _showInvestmentSheet(context, ref),
          ),
          data: (summary) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.scrollBottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PortfolioHeader(summary: summary),
                const SizedBox(height: 20),
                if (summary.byType.length > 1) ...[
                  _AllocationChart(summary: summary),
                  const SizedBox(height: 24),
                ],
                Text(
                  'HOLDINGS',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                ...summary.investments.asMap().entries.map((entry) {
                  final inv = entry.value;
                  return InvestmentCard(
                        investment: inv,
                        onTap: () =>
                            _showInvestmentSheet(context, ref, investment: inv),
                        onUpdateValue: () =>
                            _showUpdateSheet(context, ref, inv),
                      )
                      .animate(delay: (entry.key * 40).ms)
                      .fadeIn(duration: 250.ms);
                }),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showInvestmentSheet(context, ref),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Investment'),
      ),
    );
  }

  Future<void> _showInvestmentSheet(
    BuildContext context,
    WidgetRef ref, {
    Investment? investment,
  }) async {
    final isEdit = investment != null;
    final nameController = TextEditingController(text: investment?.name ?? '');
    final investedController = TextEditingController(
      text: investment != null
          ? investment.investedAmount.toStringAsFixed(0)
          : '',
    );
    final currentController = TextEditingController(
      text: investment != null
          ? investment.currentValue.toStringAsFixed(0)
          : '',
    );
    final sipAmountController = TextEditingController(
      text: investment?.currentSipAmount != null
          ? investment!.currentSipAmount!.toStringAsFixed(0)
          : '',
    );
    var type = investment?.type ?? InvestmentType.mutualFund;
    var plan = investment?.plan ?? InvestmentPlan.oneTime;
    var investedDate = investment?.investedDate ?? DateTime.now();
    var sipStartDate = investment?.sipStartDate ?? DateTime.now();
    var sipPayDay = investment?.sipPayDay ?? DateTime.now().day.clamp(1, 28);
    var sipStatus = investment?.sipStatus ?? SipStatus.live;
    final currencySymbol = ref.read(currencySymbolProvider);
    var saving = false;
    var deleting = false;

    await AppDialogManager.showBottomSheet(
      context,
      title: isEdit ? 'Edit Investment' : 'Add Investment',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving && !deleting,
            child: AbsorbPointer(
              absorbing: saving || deleting,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<InvestmentType>(
                      segments: InvestmentType.values
                          .map(
                            (t) => ButtonSegment(
                              value: t,
                              label: Text(investmentTypeLabel(t)),
                            ),
                          )
                          .toList(),
                      selected: {type},
                      onSelectionChanged: (s) => setState(() {
                        type = s.first;
                        if (type != InvestmentType.mutualFund) {
                          plan = InvestmentPlan.oneTime;
                        }
                      }),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return context.portfolioColor.withValues(
                              alpha: 0.15,
                            );
                          }
                          return null;
                        }),
                        foregroundColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return context.portfolioColor;
                          }
                          return context.textSecondary;
                        }),
                        side: WidgetStatePropertyAll(
                          BorderSide(color: context.borderColor),
                        ),
                      ),
                    ),
                    if (type == InvestmentType.mutualFund) ...[
                      const SizedBox(height: 16),
                      SegmentedButton<InvestmentPlan>(
                        segments: InvestmentPlan.values
                            .map(
                              (p) => ButtonSegment(
                                value: p,
                                label: Text(investmentPlanLabel(p)),
                              ),
                            )
                            .toList(),
                        selected: {plan},
                        onSelectionChanged: (s) =>
                            setState(() => plan = s.first),
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return context.warningColor.withValues(
                                alpha: 0.15,
                              );
                            }
                            return null;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return context.warningColor;
                            }
                            return context.textSecondary;
                          }),
                          side: WidgetStatePropertyAll(
                            BorderSide(color: context.borderColor),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: nameController,
                      labelText: 'Name',
                      icon: AppIcons.portfolio,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: investedController,
                      variant: AppTextFieldVariant.amount,
                      labelText: plan == InvestmentPlan.sip
                          ? 'Invested till now'
                          : 'Invested Amount',
                      prefixText: '$currencySymbol ',
                      icon: AppIcons.coins,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: currentController,
                      variant: AppTextFieldVariant.amount,
                      labelText: 'Current Value',
                      prefixText: '$currencySymbol ',
                      icon: AppIcons.trendingUp,
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: plan == InvestmentPlan.sip
                              ? sipStartDate
                              : investedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() {
                            if (plan == InvestmentPlan.sip) {
                              sipStartDate = picked;
                            } else {
                              investedDate = picked;
                            }
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              AppIcons.calendar,
                              size: 18,
                              color: context.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plan == InvestmentPlan.sip
                                        ? 'SIP Started On'
                                        : 'Invested On',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: context.textSecondary,
                                        ),
                                  ),
                                  Text(
                                    AppDateUtils.full(
                                      plan == InvestmentPlan.sip
                                          ? sipStartDate
                                          : investedDate,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: context.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (plan == InvestmentPlan.sip) ...[
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: sipAmountController,
                        variant: AppTextFieldVariant.amount,
                        labelText: 'Monthly SIP',
                        prefixText: '$currencySymbol ',
                        icon: Icons.repeat,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'SIP status',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<SipStatus>(
                        segments: SipStatus.values
                            .map(
                              (s) => ButtonSegment(
                                value: s,
                                label: Text(sipStatusLabel(s)),
                              ),
                            )
                            .toList(),
                        selected: {sipStatus},
                        onSelectionChanged: (s) =>
                            setState(() => sipStatus = s.first),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showAppOptionSheet<int>(
                            context,
                            title: 'Pay date (every month)',
                            selected: sipPayDay,
                            options: [
                              for (var day = 1; day <= 28; day++)
                                AppSheetOption(
                                  value: day,
                                  label: _sipPayDayLabel(day),
                                ),
                            ],
                          );
                          if (picked != null) {
                            setState(() => sipPayDay = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.calendar,
                                size: 18,
                                color: context.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pay date',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: context.textSecondary,
                                          ),
                                    ),
                                    Text(
                                      _sipPayDayLabel(sipPayDay),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: context.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: saving
                          ? 'Saving…'
                          : isEdit
                          ? 'Save Changes'
                          : 'Save Investment',
                      isLoading: saving,
                      onPressed: saving || deleting
                          ? null
                          : () async {
                              final invested = double.tryParse(
                                investedController.text.trim(),
                              );
                              final current = double.tryParse(
                                currentController.text.trim(),
                              );
                              final sipAmount = double.tryParse(
                                sipAmountController.text.trim(),
                              );
                              if (invested == null ||
                                  invested <= 0 ||
                                  current == null ||
                                  current < 0 ||
                                  (plan == InvestmentPlan.sip &&
                                      (sipAmount == null || sipAmount <= 0)) ||
                                  nameController.text.trim().isEmpty) {
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Input',
                                  message: plan == InvestmentPlan.sip
                                      ? 'Enter valid name, invested till now, current value, and current SIP amount.'
                                      : 'Enter a valid name, invested amount, and current value.',
                                );
                                return;
                              }

                              setState(() => saving = true);
                              final controller = ref.read(
                                investmentControllerProvider.notifier,
                              );
                              final bool ok;
                              if (isEdit) {
                                ok = await controller.saveInvestment(
                                  investment.copyWith(
                                    name: nameController.text.trim(),
                                    type: type,
                                    plan: plan,
                                    investedAmount: invested,
                                    currentValue: current,
                                    investedDate: plan == InvestmentPlan.oneTime
                                        ? investedDate
                                        : null,
                                    sipStartDate: plan == InvestmentPlan.sip
                                        ? sipStartDate
                                        : null,
                                    sipPayDay: plan == InvestmentPlan.sip
                                        ? sipPayDay
                                        : null,
                                    currentSipAmount: plan == InvestmentPlan.sip
                                        ? sipAmount
                                        : null,
                                    sipStatus: plan == InvestmentPlan.sip
                                        ? sipStatus
                                        : SipStatus.live,
                                    clearInvestedDate:
                                        plan != InvestmentPlan.oneTime,
                                    clearSipStartDate:
                                        plan != InvestmentPlan.sip,
                                    clearSipPayDay: plan != InvestmentPlan.sip,
                                    clearCurrentSipAmount:
                                        plan != InvestmentPlan.sip,
                                    lastUpdated: DateTime.now(),
                                  ),
                                );
                              } else {
                                ok = await controller.add(
                                  name: nameController.text,
                                  type: type,
                                  plan: plan,
                                  investedAmount: invested,
                                  currentValue: current,
                                  investedDate: plan == InvestmentPlan.oneTime
                                      ? investedDate
                                      : null,
                                  sipStartDate: plan == InvestmentPlan.sip
                                      ? sipStartDate
                                      : null,
                                  sipPayDay: plan == InvestmentPlan.sip
                                      ? sipPayDay
                                      : null,
                                  currentSipAmount: plan == InvestmentPlan.sip
                                      ? sipAmount
                                      : null,
                                  sipStatus: sipStatus,
                                );
                              }

                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.pop(context);
                                await AppDialogManager.success(
                                  context,
                                  title: isEdit
                                      ? 'Investment Updated'
                                      : 'Investment Added',
                                );
                              } else {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: 'Save Failed',
                                );
                              }
                            },
                    ),
                    if (isEdit) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: saving || deleting
                            ? null
                            : () async {
                                final confirmed = await AppDialogManager.confirm(
                                  context,
                                  title: 'Delete Investment?',
                                  message:
                                      '“${investment.name}” will be removed permanently.',
                                  confirmLabel: 'Delete',
                                );
                                if (confirmed != true || !context.mounted) {
                                  return;
                                }

                                setState(() => deleting = true);
                                final ok = await ref
                                    .read(investmentControllerProvider.notifier)
                                    .delete(investment.uuid);
                                if (!context.mounted) return;
                                if (ok) {
                                  Navigator.pop(context);
                                  await AppDialogManager.success(
                                    context,
                                    title: 'Investment Deleted',
                                  );
                                } else {
                                  setState(() => deleting = false);
                                  await AppDialogManager.error(
                                    context,
                                    title: 'Delete Failed',
                                  );
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.outflowColor,
                          side: BorderSide(color: context.outflowColor),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: deleting
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.outflowColor,
                                ),
                              )
                            : const Text('Delete Investment'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showUpdateSheet(
    BuildContext context,
    WidgetRef ref,
    Investment investment,
  ) async {
    if (investment.plan == InvestmentPlan.sip) {
      await _showSipPaymentSheet(context, ref, investment);
      return;
    }

    final valueController = TextEditingController(
      text: investment.currentValue.toStringAsFixed(0),
    );
    final currencySymbol = ref.read(currencySymbolProvider);
    var saving = false;

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Update ${investment.name}',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      controller: valueController,
                      autofocus: true,
                      enabled: !saving,
                      variant: AppTextFieldVariant.amount,
                      labelText: 'Current Value',
                      prefixText: '$currencySymbol ',
                      icon: AppIcons.trendingUp,
                    ),
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: saving ? 'Saving…' : 'Update',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final value = double.tryParse(
                                valueController.text.trim(),
                              );
                              if (value == null || value < 0) {
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Value',
                                );
                                return;
                              }
                              setState(() => saving = true);
                              final ok = await ref
                                  .read(investmentControllerProvider.notifier)
                                  .updateValue(investment, value);
                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.pop(context);
                                await AppDialogManager.success(
                                  context,
                                  title: 'Value Updated',
                                );
                              } else {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: 'Update Failed',
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSipPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    Investment investment,
  ) async {
    final now = DateTime.now();
    final existing = investment.paymentInMonth(now);
    final amountController = TextEditingController(
      text: (existing?.amount ?? investment.currentSipAmount ?? 0)
          .toStringAsFixed(0),
    );
    var paidOn = existing?.date ?? now;
    final currencySymbol = ref.read(currencySymbolProvider);
    final money = ref.read(currencyFormatterProvider);
    var saving = false;

    await AppDialogManager.showBottomSheet(
      context,
      title: existing != null ? 'Update this month’s SIP' : 'This month’s SIP',
      child: StatefulBuilder(
        builder: (context, setState) {
          final typed = double.tryParse(amountController.text.trim()) ?? 0;
          final previous = existing?.amount ?? 0;
          final projectedInvested =
              investment.totalInvested - previous + (typed > 0 ? typed : 0);
          final alreadyInCurrent = existing?.addedToCurrent ?? false;
          final currentDelta = existing == null || !alreadyInCurrent
              ? typed
              : typed - previous;
          final projectedCurrent = investment.currentValue + currentDelta;

          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      controller: amountController,
                      autofocus: true,
                      variant: AppTextFieldVariant.amount,
                      labelText: 'This month’s payment',
                      prefixText: '$currencySymbol ',
                      icon: Icons.repeat,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Paid on'),
                      subtitle: Text(AppDateUtils.full(paidOn)),
                      trailing: const Icon(AppIcons.calendar),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: paidOn,
                          firstDate: DateTime(now.year, now.month, 1),
                          lastDate: DateTime(now.year, now.month + 1, 0),
                        );
                        if (picked != null) setState(() => paidOn = picked);
                      },
                    ),
                    if (typed > 0) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Invested ${money.format(investment.totalInvested)} → ${money.format(projectedInvested)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Current ${money.format(investment.currentValue)} → ${money.format(projectedCurrent < 0 ? 0 : projectedCurrent)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: saving
                          ? 'Saving…'
                          : existing != null
                          ? 'Update payment'
                          : 'Record payment',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final amount = double.tryParse(
                                amountController.text.trim(),
                              );
                              if (amount == null || amount <= 0) {
                                await AppDialogManager.error(
                                  context,
                                  title: 'Enter this month’s SIP amount',
                                );
                                return;
                              }
                              setState(() => saving = true);
                              final ok = await ref
                                  .read(investmentControllerProvider.notifier)
                                  .recordSipPayment(
                                    investment,
                                    amount: amount,
                                    paidOn: paidOn,
                                  );
                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.pop(context);
                                await AppDialogManager.success(
                                  context,
                                  title: existing != null
                                      ? 'SIP payment updated'
                                      : 'SIP payment recorded',
                                );
                              } else {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: 'Could not save SIP payment',
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

String _sipPayDayLabel(int day) {
  final suffix = switch (day) {
    1 || 21 => 'st',
    2 || 22 => 'nd',
    3 || 23 => 'rd',
    _ => 'th',
  };
  return '$day$suffix of every month';
}

class _PortfolioHeader extends ConsumerWidget {
  const _PortfolioHeader({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final color = summary.totalGainLoss >= 0
        ? context.inflowColor
        : context.outflowColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.inflowColor,
            context.inflowColor.withValues(alpha: 0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: context.inflowColor.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Portfolio',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            money.format(summary.totalValue),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invested',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    Text(
                      money.format(summary.totalInvested),
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gain / Loss',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    Text(
                      '${summary.totalGainLoss >= 0 ? '+' : ''}${money.format(summary.totalGainLoss)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color == context.inflowColor
                            ? Colors.white
                            : const Color(0xFFFFCDD2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08);
  }
}

class _AllocationChart extends StatelessWidget {
  const _AllocationChart({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    final entries = summary.byType.entries.toList();
    final total = summary.totalValue;

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Allocation', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 36,
                      sections: List.generate(entries.length, (i) {
                        final typeTotal = entries[i].value.fold(
                          0.0,
                          (s, inv) => s + inv.currentValue,
                        );
                        return PieChartSectionData(
                          value: typeTotal,
                          color: AppColors
                              .chartColors[i % AppColors.chartColors.length],
                          radius: 24,
                          showTitle: false,
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: entries.asMap().entries.map((e) {
                      final typeTotal = e.value.value.fold(
                        0.0,
                        (s, inv) => s + inv.currentValue,
                      );
                      final percent = total > 0 ? typeTotal / total * 100 : 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.chartColors[e.key %
                                        AppColors.chartColors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                investmentTypeLabel(e.value.key),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              '${percent.toStringAsFixed(0)}%',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
