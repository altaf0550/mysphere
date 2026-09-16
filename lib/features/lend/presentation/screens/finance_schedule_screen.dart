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
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_remind_sheet.dart';

class FinanceScheduleScreen extends ConsumerWidget {
  const FinanceScheduleScreen({super.key, required this.recordUuid});

  final String recordUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(lendRecordsProvider);
    return records.when(
      loading: () => const Scaffold(body: AppListSkeleton()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          title: 'Could not load this schedule',
          message: describeError(e),
          onRetry: () => ref.invalidate(lendRecordsProvider),
        ),
      ),
      data: (list) {
        final record = list.cast<LendRecord?>().firstWhere(
          (r) => r?.uuid == recordUuid,
          orElse: () => null,
        );
        if (record == null || !record.hasFinanceTracking) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Finance record not found')),
          );
        }
        return _FinanceScheduleBody(record: record);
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
              if (deleted && context.mounted) context.pop();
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
                context.pop();
                await AppDialogManager.success(
                  context,
                  title: 'Finance Deleted',
                );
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
                    ledger.accrualDays == 0
                        ? 'Interest till today'
                        : 'Interest till today (${ledger.accrualDays} days)',
                    money.format(
                      ledger.accruedInterest + ledger.unpaidInterest,
                    ),
                  ),
                  _moneyRow(
                    context,
                    'Payable till today',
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
                  if (ledger.nextInterestDueDate != null)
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
                if (record.dueDate != null)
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
            AnimatedButton(
              label: 'Record Payment',
              color: context.warningColor,
              onPressed: () => _showReducingPaymentSheet(context, ref),
            ),
            const SizedBox(height: 8),
            Text(
              'Payable till today includes interest for every day since the last payment — even after a due date has passed. Pay that amount, a round figure, or any amount you settle.',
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

  Future<void> _showReducingPaymentSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final currencySymbol = ref.read(currencySymbolProvider);
    final money = ref.read(currencyFormatterProvider);
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Record Payment',
      child: _ReducingPaymentForm(
        record: record,
        currencySymbol: currencySymbol,
        money: money,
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

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Finance Entry #${entry.number}',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _moneyRow(
              context,
              'Interest Due',
              ref.read(currencyFormatterProvider).format(entry.interestDue),
            ),
            _moneyRow(
              context,
              'Principal Due',
              ref.read(currencyFormatterProvider).format(entry.principalDue),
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
              label: 'Save Payment',
              color: context.warningColor,
              onPressed: () async {
                final amount = double.tryParse(amountController.text.trim());
                if (amount == null || amount < 0) {
                  await AppDialogManager.error(
                    context,
                    title: 'Invalid Amount',
                  );
                  return;
                }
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
                Navigator.pop(context);
                if (ok) {
                  await AppDialogManager.success(
                    context,
                    title: 'Payment Recorded',
                  );
                } else {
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

class _ReducingPaymentForm extends ConsumerStatefulWidget {
  const _ReducingPaymentForm({
    required this.record,
    required this.currencySymbol,
    required this.money,
  });

  final LendRecord record;
  final String currencySymbol;
  final CurrencyFormatter money;

  @override
  ConsumerState<_ReducingPaymentForm> createState() =>
      _ReducingPaymentFormState();
}

class _ReducingPaymentFormState extends ConsumerState<_ReducingPaymentForm> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late DateTime _paidDate;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();
    _paidDate = DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  FinancePayment? get _preview {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) return null;
    final principal = widget.record.principalAmount;
    final rate = widget.record.interestRatePerHundred;
    if (principal == null || rate == null) return null;
    final replayed = replayFinancePayments(
      originalPrincipal: principal,
      ratePerHundredPerMonth: rate,
      startDate: widget.record.date,
      payments: [
        ...widget.record.financePayments,
        FinancePayment(uuid: 'preview', date: _paidDate, amount: amount),
      ],
    );
    return replayed.isEmpty ? null : replayed.last;
  }

  FinanceLedgerSnapshot? get _asOf {
    final principal = widget.record.principalAmount;
    final rate = widget.record.interestRatePerHundred;
    if (principal == null || rate == null) return null;
    return snapshotFinanceLedger(
      originalPrincipal: principal,
      ratePerHundredPerMonth: rate,
      startDate: widget.record.date,
      payments: widget.record.financePayments,
      asOf: _paidDate,
    );
  }

  void _fillAmount(double amount) {
    final text = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final asOf = _asOf;
    final payable = asOf?.amountDue ?? 0;
    final interestDue = asOf == null
        ? 0.0
        : roundFinanceMoney(asOf.accruedInterest + asOf.unpaidInterest);
    final typed = double.tryParse(_amountController.text.trim());
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (asOf != null) ...[
            _row(
              context,
              'Outstanding principal',
              widget.money.format(asOf.outstandingPrincipal),
            ),
            _row(
              context,
              asOf.accrualDays == 0
                  ? 'Interest till this date'
                  : 'Interest till this date (${asOf.accrualDays} days)',
              widget.money.format(interestDue),
            ),
            _row(context, 'Payable on this date', widget.money.format(payable)),
            const SizedBox(height: 8),
            Text(
              'Suggested only — pay this, a round-off, or any amount you both agree. Interest till the paid date is taken first; the rest reduces principal.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (payable > 0)
                  AppChip(
                    label: 'Pay in full',
                    dense: true,
                    selected: typed == payable,
                    color: context.warningColor,
                    onTap: () => _fillAmount(payable),
                  ),
                if (interestDue > 0.005 && interestDue < payable)
                  AppChip(
                    label: 'Interest only',
                    dense: true,
                    selected: typed == interestDue,
                    color: context.warningColor,
                    onTap: () => _fillAmount(interestDue),
                  ),
                for (final round in financeRoundOffSuggestions(payable))
                  AppChip(
                    label: widget.money.formatTrim(round),
                    dense: true,
                    selected: typed == round,
                    color: context.warningColor,
                    onTap: () => _fillAmount(round),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          AppTextField(
            controller: _amountController,
            variant: AppTextFieldVariant.amount,
            labelText: 'Amount paid',
            prefixText: '${widget.currencySymbol} ',
            icon: AppIcons.checkCircle,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _noteController,
            labelText: 'Note (optional)',
            icon: Icons.edit_note_outlined,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _paidDate,
                firstDate: widget.record.date,
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                setState(() => _paidDate = picked);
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
              child: Text('Paid date: ${AppDateUtils.full(_paidDate)}'),
            ),
          ),
          if (preview != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.warningColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _row(
                    context,
                    'Goes to interest',
                    widget.money.format(preview.interestPortion),
                  ),
                  _row(
                    context,
                    'Goes to principal',
                    widget.money.format(preview.principalPortion),
                  ),
                  _row(
                    context,
                    'Principal after',
                    widget.money.format(preview.principalAfter),
                  ),
                  if (preview.unpaidInterestAfter > 0)
                    _row(
                      context,
                      'Unpaid interest left',
                      widget.money.format(preview.unpaidInterestAfter),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          AnimatedButton(
            label: 'Save Payment',
            color: context.warningColor,
            onPressed: () async {
              final amount = double.tryParse(_amountController.text.trim());
              if (amount == null || amount <= 0) {
                await AppDialogManager.error(context, title: 'Invalid Amount');
                return;
              }
              final ok = await ref
                  .read(lendControllerProvider.notifier)
                  .recordReducingBalancePayment(
                    widget.record,
                    paidAmount: amount,
                    paidDate: _paidDate,
                    note: _noteController.text.trim(),
                  );
              if (!context.mounted) return;
              Navigator.pop(context);
              if (ok) {
                await AppDialogManager.success(
                  context,
                  title: 'Payment Recorded',
                );
              } else {
                await AppDialogManager.error(context, title: 'Payment Failed');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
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
              Text(
                AppDateUtils.full(payment.date),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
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
            'Interest ${money.format(payment.interestPortion)} · Principal ${money.format(payment.principalPortion)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Principal left ${money.format(payment.principalAfter)}'
            '${payment.unpaidInterestAfter > 0 ? ' · Unpaid interest ${money.format(payment.unpaidInterestAfter)}' : ''}',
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
