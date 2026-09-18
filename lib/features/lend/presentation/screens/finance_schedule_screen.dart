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
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';
import 'package:mysphere/features/lend/presentation/widgets/finance_payment_sheet.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_remind_sheet.dart';

class FinanceScheduleScreen extends ConsumerStatefulWidget {
  const FinanceScheduleScreen({super.key, required this.recordUuid});

  final String recordUuid;

  @override
  ConsumerState<FinanceScheduleScreen> createState() =>
      _FinanceScheduleScreenState();
}

class _FinanceScheduleScreenState extends ConsumerState<FinanceScheduleScreen> {
  LendRecord? _lastRecord;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(lendRecordsProvider);
    return records.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => _lastRecord == null
          ? const Scaffold(body: AppListSkeleton())
          : _FinanceScheduleBody(record: _lastRecord!),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          title: 'Could not load this schedule',
          message: describeError(e),
          onRetry: () => ref.invalidate(lendRecordsProvider),
        ),
      ),
      data: (list) {
        LendRecord? record;
        for (final item in list) {
          if (item.uuid == widget.recordUuid && item.hasFinanceTracking) {
            record = item;
            break;
          }
        }
        if (record != null) _lastRecord = record;
        final shown = record ?? _lastRecord;
        if (shown == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/lend');
          });
          return const Scaffold(body: SizedBox.shrink());
        }
        return _FinanceScheduleBody(record: shown);
      },
    );
  }
}

class _FinanceScheduleBody extends ConsumerWidget {
  const _FinanceScheduleBody({required this.record});

  final LendRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final reducing = record.usesReducingBalance;
    final ledger = record.financeLedger;
    final next = record.nextDueFinanceInstallment;
    return Scaffold(
      appBar: AppBar(
        title: Text(record.itemName ?? 'Finance'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
        actions: [
          if (record.canRemind)
            IconButton(
              tooltip: 'Remind on WhatsApp',
              onPressed: () => showLendRemindSheet(context, ref, record),
              icon: const Icon(Icons.chat_outlined),
            ),
          IconButton(
            tooltip: 'Edit Finance',
            onPressed: () async {
              final deleted = await showLendRecordSheet(
                context,
                ref,
                record: record,
              );
              if (deleted && context.mounted) context.go('/lend');
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete Finance',
            onPressed: () async {
              final confirmed = await AppDialogManager.confirm(
                context,
                title: 'Delete Finance?',
                message:
                    'This finance record and its payments will be removed permanently.',
                confirmLabel: 'Delete',
              );
              if (confirmed != true || !context.mounted) return;
              final ok = await ref
                  .read(lendControllerProvider.notifier)
                  .delete(record.uuid);
              if (!context.mounted) return;
              if (ok) {
                await AppDialogManager.success(
                  context,
                  title: 'Finance Deleted',
                );
                if (context.mounted) context.go('/lend');
              } else {
                await AppDialogManager.error(context, title: 'Delete Failed');
              }
            },
            icon: Icon(AppIcons.trash, color: context.outflowColor),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.personName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (record.itemName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    record.itemName!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
                if (record.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    record.description!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  financeRepaymentStyleLabel(
                    record.financeRepaymentStyle ??
                        FinanceRepaymentStyle.reducingBalance,
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.warningColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                _moneyRow(
                  context,
                  lendTakenGivenOnLabel(record.direction),
                  AppDateUtils.full(record.startDate),
                ),
                _moneyRow(
                  context,
                  'Principal',
                  money.format(record.principalAmount ?? 0),
                ),
                _moneyRow(
                  context,
                  'Interest Rate',
                  '${record.interestRatePerHundred ?? 0} per ₹100 / month',
                ),
                _moneyRow(
                  context,
                  'Tenure',
                  record.isOpenEndedFinance
                      ? 'Open-ended until settled'
                      : record.financeTenureMonths == null
                      ? '—'
                      : '${record.financeTenureMonths} months',
                ),
                if (!record.isOpenEndedFinance &&
                    record.financeTenureMonths != null)
                  _moneyRow(
                    context,
                    'Expected end',
                    AppDateUtils.full(
                      financeAddMonths(
                        record.startDate,
                        record.financeTenureMonths!,
                      ),
                    ),
                  ),
                if (reducing && ledger != null) ...[
                  _moneyRow(
                    context,
                    'Outstanding principal',
                    money.format(ledger.outstandingPrincipal),
                    emphasize: true,
                  ),
                  _moneyRow(
                    context,
                    ledger.principalCleared
                        ? 'Pending interest'
                        : ledger.accrualDays == 0
                        ? 'Interest till today'
                        : 'Interest till today (${ledger.accrualDays} days)',
                    money.format(ledger.pendingInterest),
                  ),
                  _moneyRow(
                    context,
                    ledger.principalCleared
                        ? 'Left to collect'
                        : 'Payable till today',
                    money.format(ledger.amountDue),
                    emphasize: true,
                  ),
                  _moneyRow(
                    context,
                    'Total paid',
                    money.format(ledger.totalPaid),
                  ),
                  _moneyRow(
                    context,
                    'Interest collected',
                    money.format(ledger.interestCollected),
                  ),
                  _moneyRow(
                    context,
                    'Principal collected',
                    money.format(ledger.principalCollected),
                  ),
                  if (ledger.interestOnlyRemaining)
                    _moneyRow(
                      context,
                      'Next',
                      'Collect interest — principal is cleared',
                    )
                  else if (ledger.nextInterestDueDate != null)
                    _moneyRow(
                      context,
                      'Next interest check',
                      AppDateUtils.full(ledger.nextInterestDueDate!),
                    ),
                ] else ...[
                  _moneyRow(
                    context,
                    'Remaining',
                    money.format(record.remaining),
                    emphasize: true,
                  ),
                  if (record.financeRunningExtraInterest > 0)
                    _moneyRow(
                      context,
                      'Extra after last due (${financeDaysPastScheduleEnd(schedule: record.financeInstallments)} days)',
                      money.format(record.financeRunningExtraInterest),
                    ),
                ],
                if (!reducing && record.dueDate != null)
                  _moneyRow(
                    context,
                    'Due date',
                    AppDateUtils.full(record.dueDate!),
                  ),
                if (!reducing && next != null)
                  _moneyRow(
                    context,
                    'Next Due',
                    '${AppDateUtils.full(next.dueDate)} · ${money.format(next.needToPay)}',
                  ),
              ],
            ),
          ),
          if (reducing && record.status != LendStatus.settled) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: AnimatedButton(
                label: 'Make payment',
                color: context.warningColor,
                expand: false,
                icon: Icons.payments_outlined,
                onPressed: () => showFinancePaymentSheet(context, ref, record),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ledger != null && ledger.interestOnlyRemaining
                  ? 'Principal is cleared. Collect the pending interest — no further interest is added.'
                  : 'Pay interest, principal, or settle both. Overdue does not block payment. Interest uses remaining principal until principal is cleared.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            reducing ? 'Payment history' : 'Payment Schedule',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (reducing) ...[
            if (ledger == null || ledger.payments.isEmpty)
              Text(
                'No payments yet.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              )
            else
              ...ledger.payments.map(
                (payment) => _FinancePaymentRow(payment: payment, money: money),
              ),
          ] else
            ...record.financeInstallments.map(
              (entry) => _FinanceRow(
                entry: entry,
                money: money,
                onTap: () => _showInstallmentSheet(context, ref, entry),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showInstallmentSheet(
    BuildContext context,
    WidgetRef ref,
    FinanceInstallment entry,
  ) async {
    final extra = record.financeRunningExtraInterest;
    final lastNumber = record.financeInstallments.isEmpty
        ? 0
        : record.financeInstallments
              .map((e) => e.number)
              .reduce((a, b) => a > b ? a : b);
    final extraOnThis = entry.number == lastNumber ? extra : 0.0;
    final suggested = roundFinanceMoney(entry.needToPay + extraOnThis);
    final amountController = TextEditingController(
      text: entry.paidAmount == 0 ? '' : entry.paidAmount.toStringAsFixed(0),
    );
    final noteController = TextEditingController(text: entry.note ?? '');
    var paidDate = entry.paidDate ?? DateTime.now();
    final currencySymbol = ref.read(currencySymbolProvider);
    var saving = false;

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Finance Entry #${entry.number}',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _moneyRow(
                    context,
                    'Interest Due',
                    ref
                        .read(currencyFormatterProvider)
                        .format(entry.interestDue),
                  ),
                  _moneyRow(
                    context,
                    'Principal Due',
                    ref
                        .read(currencyFormatterProvider)
                        .format(entry.principalDue),
                  ),
                  _moneyRow(
                    context,
                    'Need to Pay',
                    ref.read(currencyFormatterProvider).format(entry.needToPay),
                  ),
                  if (extraOnThis > 0)
                    _moneyRow(
                      context,
                      'Extra till today',
                      ref.read(currencyFormatterProvider).format(extraOnThis),
                    ),
                  if (extraOnThis > 0)
                    _moneyRow(
                      context,
                      'Payable till today',
                      ref.read(currencyFormatterProvider).format(suggested),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Pay the suggested amount, a round figure, or any amount you settle.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: amountController,
                    variant: AppTextFieldVariant.amount,
                    labelText: 'Amount Paid',
                    prefixText: '$currencySymbol ',
                    icon: AppIcons.checkCircle,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: noteController,
                    labelText: 'Note (optional)',
                    icon: Icons.edit_note_outlined,
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: paidDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        paidDate = picked;
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Text('Paid Date: ${AppDateUtils.full(paidDate)}'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AnimatedButton(
                    label: saving ? 'Saving…' : 'Save Payment',
                    color: context.warningColor,
                    isLoading: saving,
                    onPressed: saving
                        ? null
                        : () async {
                            final amount = double.tryParse(
                              amountController.text.trim(),
                            );
                            if (amount == null || amount < 0) {
                              await AppDialogManager.error(
                                context,
                                title: 'Invalid Amount',
                              );
                              return;
                            }
                            setState(() => saving = true);
                            final ok = await ref
                                .read(lendControllerProvider.notifier)
                                .recordFinancePayment(
                                  record,
                                  entry.number,
                                  paidAmount: amount,
                                  paidDate: paidDate,
                                  note: noteController.text.trim(),
                                );
                            if (!context.mounted) return;
                            if (ok) {
                              Navigator.pop(context);
                              await AppDialogManager.success(
                                context,
                                title: 'Payment Recorded',
                              );
                            } else {
                              setState(() => saving = false);
                              await AppDialogManager.error(
                                context,
                                title: 'Payment Failed',
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _moneyRow(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancePaymentRow extends StatelessWidget {
  const _FinancePaymentRow({required this.payment, required this.money});

  final FinancePayment payment;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${payment.kindLabel} · ${AppDateUtils.full(payment.date)}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                money.format(payment.amount),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            payment.principalAfter <= 0.005 && payment.unpaidInterestAfter > 0
                ? 'Principal cleared · Interest left ${money.format(payment.unpaidInterestAfter)}'
                : 'Interest ${money.format(payment.interestPortion)} · Principal ${money.format(payment.principalPortion)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            payment.principalAfter <= 0.005 &&
                    payment.unpaidInterestAfter <= 0.005
                ? 'Settled in full'
                : 'Principal left ${money.format(payment.principalAfter)}'
                      '${payment.unpaidInterestAfter > 0 ? ' · Interest still due ${money.format(payment.unpaidInterestAfter)}' : ''}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          if (payment.note != null && payment.note!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              payment.note!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _FinanceRow extends StatelessWidget {
  const _FinanceRow({
    required this.entry,
    required this.money,
    required this.onTap,
  });

  final FinanceInstallment entry;
  final CurrencyFormatter money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.status) {
      FinanceInstallmentStatus.paid => context.inflowColor,
      FinanceInstallmentStatus.partial => context.warningColor,
      FinanceInstallmentStatus.overdue => context.outflowColor,
      FinanceInstallmentStatus.pending => context.textSecondary,
    };
    return Material(
      color: context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Entry ${entry.number}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const Spacer(),
                  Text(
                    entry.status.name,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Due ${AppDateUtils.full(entry.dueDate)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              const SizedBox(height: 6),
              Text(
                'Interest ${money.format(entry.interestDue)} · Principal ${money.format(entry.principalDue)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Need ${money.format(entry.needToPay)} · Paid ${money.format(entry.paidAmount)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
