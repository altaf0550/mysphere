import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/mpaise_lottie.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';

/// Preview monthly income/expense templates for the selected month and
/// approve them into the actual transaction track.
class MonthlyPreviewScreen extends ConsumerStatefulWidget {
  const MonthlyPreviewScreen({super.key});

  @override
  ConsumerState<MonthlyPreviewScreen> createState() =>
      _MonthlyPreviewScreenState();
}

class _MonthlyPreviewScreenState extends ConsumerState<MonthlyPreviewScreen> {
  final _busyIds = <String>{};
  bool _approvingAll = false;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final pending = ref.watch(pendingRecurringForMonthProvider);
    final money = ref.watch(currencyFormatterProvider);
    final canPop = GoRouter.of(context).canPop();

    final incomeTotal = pending
        .where((t) => t.isIncome)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final expenseTotal = pending
        .where((t) => !t.isIncome)
        .fold<double>(0, (sum, t) => sum + t.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly preview'),
        leading: canPop
            ? IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(AppIcons.back),
              )
            : null,
        actions: [
          TextButton(
            onPressed: () => context.push('/settings/recurring'),
            child: const Text('Manage'),
          ),
        ],
      ),
      body: pending.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.checkCircle,
                      size: 48,
                      color: context.inflowColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nothing pending for ${AppDateUtils.monthYear(month)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mark income or expenses as Monthly when you add them, '
                      'or manage templates in Settings.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: 'Open monthly settings',
                      onPressed: () => context.push('/settings/recurring'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              children: [
                Text(
                  'Review what should land in ${AppDateUtils.monthYear(month)}. '
                  'Approve to add it to your actual records, or skip for this month.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                CustomCard(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TotalChip(
                          label: 'Income',
                          value: money.format(incomeTotal),
                          color: context.inflowColor,
                        ),
                      ),
                      Expanded(
                        child: _TotalChip(
                          label: 'Expense',
                          value: money.format(expenseTotal),
                          color: context.outflowColor,
                        ),
                      ),
                      Expanded(
                        child: _TotalChip(
                          label: 'Items',
                          value: '${pending.length}',
                          color: context.emiColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final template in pending) ...[
                  _PendingTile(
                    template: template,
                    month: month,
                    money: money,
                    busy: _busyIds.contains(template.uuid),
                    onApprove: () => _approve(template, month),
                    onSkip: () => _skip(template, month),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
      bottomNavigationBar: pending.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: AnimatedButton(
                label: 'Approve all',
                isLoading: _approvingAll,
                onPressed: () => _approveAll(pending, month),
                color: context.inflowColor,
              ),
            ),
    );
  }

  Future<void> _approve(RecurringTemplate template, DateTime month) async {
    setState(() => _busyIds.add(template.uuid));
    final ok = await ref
        .read(recurringControllerProvider.notifier)
        .approveForMonth(template, month);
    if (!mounted) return;
    setState(() => _busyIds.remove(template.uuid));
    if (!ok) {
      await AppDialogManager.error(
        context,
        title: 'Could not approve',
        message:
            'Check card or savings details for “${template.title}”, then try again.',
      );
    }
  }

  Future<void> _skip(RecurringTemplate template, DateTime month) async {
    setState(() => _busyIds.add(template.uuid));
    final ok = await ref
        .read(recurringControllerProvider.notifier)
        .skipForMonth(template, month);
    if (!mounted) return;
    setState(() => _busyIds.remove(template.uuid));
    if (!ok) {
      await AppDialogManager.error(
        context,
        title: 'Could not skip',
        message: 'Please try again.',
      );
    }
  }

  Future<void> _approveAll(
    List<RecurringTemplate> templates,
    DateTime month,
  ) async {
    setState(() => _approvingAll = true);
    final count = await ref
        .read(recurringControllerProvider.notifier)
        .approveAllForMonth(templates, month);
    if (!mounted) return;
    setState(() => _approvingAll = false);
    if (count == 0) {
      await AppDialogManager.error(
        context,
        title: 'Nothing approved',
        message: 'Could not add these items. Check card or savings details.',
      );
    } else if (count < templates.length) {
      await AppDialogManager.success(
        context,
        title: 'Partially approved',
        message: 'Added $count of ${templates.length}. Review the rest.',
      );
    } else {
      await AppDialogManager.success(
        context,
        title: 'Month updated',
        message: 'Added $count monthly items to your records.',
      );
      if (mounted) context.pop();
    }
  }
}

class _TotalChip extends StatelessWidget {
  const _TotalChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.template,
    required this.month,
    required this.money,
    required this.busy,
    required this.onApprove,
    required this.onSkip,
  });

  final RecurringTemplate template;
  final DateTime month;
  final CurrencyFormatter money;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final accent = template.isIncome
        ? context.inflowColor
        : context.outflowColor;
    final date = template.dateForMonth(month);

    return CustomCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  template.isIncome
                      ? AppIcons.trendingUp
                      : AppIcons.trendingDown,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${template.category?.name ?? template.categoryId}'
                      ' · Day ${date.day}'
                      ' · ${paymentMethodLabel(template.paymentMethod)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                money.format(template.amount),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onSkip,
                  child: const Text('Skip'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onApprove,
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  child: busy
                      ? const MpaiseLottie(
                          MpaiseMotion.button,
                          size: 24,
                          onDark: true,
                        )
                      : const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
