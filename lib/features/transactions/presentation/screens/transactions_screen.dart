import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/core/widgets/app_snack.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';
import 'package:mysphere/core/widgets/month_year_picker.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';
import 'package:mysphere/features/transactions/presentation/widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(filteredTransactionsProvider);
    final allTxns = ref.watch(transactionsProvider);
    final months = ref.watch(recordMonthsProvider).valueOrNull ?? const [];
    final filter = ref.watch(transactionFilterProvider);
    final month = ref.watch(selectedMonthProvider);
    final money = ref.watch(currencyFormatterProvider);
    final recurringOn = ref.watch(moduleRecurringEnabledProvider);
    final pendingMonthly = ref.watch(pendingRecurringForMonthProvider);
    final duplicateIncome = ref.watch(duplicateIncomeForMonthProvider);
    if (recurringOn) ref.watch(recurringAutoReconcileProvider);

    return Scaffold(
      body: SafeArea(
        child: AppPageWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Records',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Statement',
                      onPressed: () => context.push('/reports/statement'),
                      icon: Icon(
                        AppIcons.receipt,
                        color: context.portfolioColor,
                      ),
                    ),
                  ],
                ),
              ),
              AppGap.sm,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _RecordsMonthSpinner(
                  month: month,
                  months: months,
                  onMonthChanged: (next) {
                    ref.read(selectedMonthProvider.notifier).state = DateTime(
                      next.year,
                      next.month,
                    );
                  },
                ),
              ),
              AppGap.sm,
              _MonthTotals(records: txns.valueOrNull ?? const [], money: money),
              AppGap.sm,
              _FilterChips(filter: filter, ref: ref),
              if (filter == null && duplicateIncome.isNotEmpty) ...[
                AppGap.sm,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Material(
                    color: context.outflowColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            AppIcons.alertCircle,
                            color: context.outflowColor,
                          ),
                          AppGap.hSm,
                          Expanded(
                            child: Text(
                              'Possible duplicate income this month '
                              '(${duplicateIncome.length} matching records). '
                              'Delete the extra one here — removing a monthly '
                              'template in Settings does not change your balance.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (recurringOn &&
                  filter == null &&
                  pendingMonthly.isNotEmpty) ...[
                AppGap.sm,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Material(
                    color: context.warningColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push('/monthly-preview'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              AppIcons.calendar,
                              color: context.warningColor,
                            ),
                            AppGap.hSm,
                            Expanded(
                              child: Text(
                                '${pendingMonthly.length} monthly item'
                                '${pendingMonthly.length == 1 ? '' : 's'} '
                                'ready — preview and approve',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Icon(
                              AppIcons.chevronRight,
                              color: context.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              AppGap.xs,
              Expanded(
                child: AppAsyncView<List<Transaction>>(
                  value: txns,
                  errorTitle: 'Could not load your records',
                  onRetry: () => ref.invalidate(filteredTransactionsProvider),
                  isEmpty: (list) => list.isEmpty,
                  empty: AppEmptyState(
                    icon: AppIcons.transactions,
                    title: filter == null
                        ? 'No records in ${AppDateUtils.monthYear(month)}'
                        : 'Nothing matches this filter',
                    message: filter == null
                        ? (allTxns.valueOrNull?.isEmpty ?? true)
                              ? 'Add your first income or expense to start this month.'
                              : 'Pick another month, or add a record here.'
                        : 'Try Income, Expense, or show all for this month.',
                    actionLabel: filter == null ? 'Add record' : 'Show all',
                    actionIcon: filter == null ? AppIcons.add : null,
                    onAction: () {
                      if (filter == null) {
                        context.push('/transactions/add');
                      } else {
                        ref.read(transactionFilterProvider.notifier).state =
                            null;
                      }
                    },
                  ),
                  data: (list) => ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.scrollBottom,
                    ),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final txn = list[index];
                      return AppStagger.item(
                        index: index,
                        child: TransactionTile(
                          transaction: txn,
                          onTap: () =>
                              context.push('/transactions/edit', extra: txn),
                          onDelete: () => _confirmDelete(context, ref, txn),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Transaction txn,
  ) async {
    final confirmed = await AppDialogManager.confirm(
      context,
      title: 'Delete record?',
      message: '“${txn.title}” will be removed permanently.',
      confirmLabel: 'Delete',
    );
    if (confirmed != true || !context.mounted) return false;

    final ok = await ref
        .read(transactionControllerProvider.notifier)
        .delete(txn.uuid);
    if (!context.mounted) return ok;

    if (ok) {
      AppSnack.success(context, 'Record deleted');
    } else {
      AppSnack.error(context, 'Could not delete that. Please try again.');
    }
    return ok;
  }
}

class _RecordsMonthSpinner extends StatelessWidget {
  const _RecordsMonthSpinner({
    required this.month,
    required this.months,
    required this.onMonthChanged,
  });

  final DateTime month;
  final List<DateTime> months;
  final ValueChanged<DateTime> onMonthChanged;

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  List<int> get _years {
    final years = months.map((m) => m.year).toSet();
    years.add(DateTime.now().year);
    years.add(month.year);
    return years.toList()..sort();
  }

  List<DateTime> get _monthsInYear {
    final map = <int, DateTime>{
      for (final m in months.where((m) => m.year == month.year)) m.month: m,
    };
    map[month.month] = DateTime(month.year, month.month);
    return map.values.toList()..sort((a, b) => a.month.compareTo(b.month));
  }

  @override
  Widget build(BuildContext context) {
    final years = _years;
    final yearMonths = _monthsInYear;
    final canPrevYear = years.any((y) => y < month.year);
    final canNextYear = years.any((y) => y > month.year);
    final available = months.toSet();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous year',
                onPressed: canPrevYear
                    ? () => _selectYear(years.lastWhere((y) => y < month.year))
                    : null,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: context.textSecondary,
                ),
              ),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _openPicker(context, available),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${month.year}',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.unfold_more_rounded,
                            size: 18,
                            color: context.portfolioColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next year',
                onPressed: canNextYear
                    ? () => _selectYear(years.firstWhere((y) => y > month.year))
                    : null,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: yearMonths.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final value = yearMonths[index];
                final selected = isSameCalendarMonth(value, month);
                final isCurrent = isSameCalendarMonth(value, DateTime.now());
                return ChoiceChip(
                  label: Text(
                    isCurrent
                        ? '${_monthNames[value.month - 1]} · Now'
                        : _monthNames[value.month - 1],
                  ),
                  selected: selected,
                  onSelected: (_) => onMonthChanged(value),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  selectedColor: context.portfolioColor.withValues(alpha: 0.16),
                  labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected
                        ? context.portfolioColor
                        : context.textPrimary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: selected
                        ? context.portfolioColor.withValues(alpha: 0.45)
                        : context.borderColor,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _selectYear(int year) {
    final inYear = months.where((m) => m.year == year).toList()
      ..sort((a, b) => a.month.compareTo(b.month));
    if (inYear.isEmpty) {
      onMonthChanged(DateTime(year, 1));
      return;
    }
    if (year == DateTime.now().year) {
      onMonthChanged(DateTime(year, DateTime.now().month));
      return;
    }
    onMonthChanged(inYear.last);
  }

  Future<void> _openPicker(
    BuildContext context,
    Set<DateTime> available,
  ) async {
    final bounds =
        available.isEmpty
              ? [DateTime(DateTime.now().year, DateTime.now().month)]
              : available.toList()
          ..sort();
    final picked = await showMonthYearPicker(
      context: context,
      initialMonth: month,
      firstDate: bounds.first,
      lastDate: bounds.last,
      availableMonths: available,
    );
    if (picked != null) {
      onMonthChanged(DateTime(picked.year, picked.month));
    }
  }
}

class _MonthTotals extends StatelessWidget {
  const _MonthTotals({required this.records, required this.money});

  final List<Transaction> records;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    var inflow = 0.0;
    var outflow = 0.0;
    for (final t in records) {
      if (t.type == TransactionType.income) {
        inflow += t.amount;
      } else if (t.type == TransactionType.expense) {
        outflow += t.amount;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _stat(context, 'In', money.format(inflow), context.inflowColor),
          const SizedBox(width: 10),
          _stat(context, 'Out', money.format(outflow), context.outflowColor),
          const SizedBox(width: 10),
          _stat(
            context,
            'Records',
            '${records.length}',
            context.portfolioColor,
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.filter, required this.ref});

  final TransactionType? filter;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _chip(context, 'All', null),
          AppGap.hXs,
          _chip(context, 'Income', TransactionType.income),
          AppGap.hXs,
          _chip(context, 'Expense', TransactionType.expense),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, TransactionType? type) {
    return AppChip(
      label: label,
      selected: filter == type,
      color: switch (type) {
        null => context.portfolioColor,
        TransactionType.income => context.inflowColor,
        TransactionType.expense => context.outflowColor,
        TransactionType.transfer => context.portfolioColor,
      },
      onTap: () => ref.read(transactionFilterProvider.notifier).state = type,
    );
  }
}
