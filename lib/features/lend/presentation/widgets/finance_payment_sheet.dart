import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';

Future<void> showFinancePaymentSheet(
  BuildContext context,
  WidgetRef ref,
  LendRecord record,
) async {
  if (!record.usesReducingBalance || record.status == LendStatus.settled) {
    return;
  }
  final currencySymbol = ref.read(currencySymbolProvider);
  final money = ref.read(currencyFormatterProvider);
  await AppDialogManager.showBottomSheet(
    context,
    title: 'Make payment',
    child: _FinancePaymentForm(
      record: record,
      currencySymbol: currencySymbol,
      money: money,
    ),
  );
}

class _FinancePaymentForm extends ConsumerStatefulWidget {
  const _FinancePaymentForm({
    required this.record,
    required this.currencySymbol,
    required this.money,
  });

  final LendRecord record;
  final String currencySymbol;
  final CurrencyFormatter money;

  @override
  ConsumerState<_FinancePaymentForm> createState() =>
      _FinancePaymentFormState();
}

class _FinancePaymentFormState extends ConsumerState<_FinancePaymentForm> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late DateTime _paidDate;
  var _applyTo = FinancePaymentApplyTo.interest;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();
    _paidDate = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final asOf = _asOf;
      if (asOf == null) return;
      if (asOf.principalCleared) {
        _selectKind(FinancePaymentApplyTo.interest, asOf);
      } else if (asOf.pendingInterest <= 0.005) {
        _selectKind(FinancePaymentApplyTo.principal, asOf);
      } else {
        _selectKind(FinancePaymentApplyTo.interest, asOf);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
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
        FinancePayment(
          uuid: 'preview',
          date: _paidDate,
          amount: amount,
          applyTo: _applyTo,
        ),
      ],
    );
    return replayed.isEmpty ? null : replayed.last;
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

  void _selectKind(FinancePaymentApplyTo kind, FinanceLedgerSnapshot asOf) {
    setState(() => _applyTo = kind);
    switch (kind) {
      case FinancePaymentApplyTo.interest:
        if (asOf.pendingInterest > 0.005) _fillAmount(asOf.pendingInterest);
      case FinancePaymentApplyTo.principal:
        if (asOf.outstandingPrincipal > 0.005) {
          _fillAmount(asOf.outstandingPrincipal);
        }
      case FinancePaymentApplyTo.auto:
        if (asOf.amountDue > 0.005) _fillAmount(asOf.amountDue);
    }
  }

  String _kindHint(FinanceLedgerSnapshot asOf) {
    if (asOf.principalCleared) {
      return 'Principal is already cleared. This only collects the pending interest — no more interest will be added.';
    }
    return switch (_applyTo) {
      FinancePaymentApplyTo.interest =>
        'Pays interest only. Extra, if any, reduces principal. Principal stays as-is until you pay it.',
      FinancePaymentApplyTo.principal =>
        'Pays principal first. Pending interest stays due. If you pay the whole principal, interest stops and only that pending interest is left to collect.',
      FinancePaymentApplyTo.auto =>
        'Interest first, leftover to principal. Use this to settle everything in one amount.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final asOf = _asOf;
    final payable = asOf?.amountDue ?? 0;
    final interestDue = asOf?.pendingInterest ?? 0;
    final principalLeft = asOf?.outstandingPrincipal ?? 0;
    final typed = double.tryParse(_amountController.text.trim());

    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (asOf != null) ...[
                _row(
                  context,
                  'Outstanding principal',
                  widget.money.format(principalLeft),
                ),
                _row(
                  context,
                  asOf.accrualDays == 0
                      ? 'Interest till this date'
                      : 'Interest till this date (${asOf.accrualDays} days)',
                  widget.money.format(interestDue),
                ),
                _row(
                  context,
                  asOf.principalCleared
                      ? 'Pending interest'
                      : 'Payable on this date',
                  widget.money.format(payable),
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final kinds = <ButtonSegment<FinancePaymentApplyTo>>[
                      if (!asOf.principalCleared && principalLeft > 0.005)
                        const ButtonSegment(
                          value: FinancePaymentApplyTo.principal,
                          label: Text('Principal'),
                        ),
                      if (interestDue > 0.005)
                        const ButtonSegment(
                          value: FinancePaymentApplyTo.interest,
                          label: Text('Interest'),
                        ),
                      if (!asOf.principalCleared &&
                          principalLeft > 0.005 &&
                          interestDue > 0.005)
                        const ButtonSegment(
                          value: FinancePaymentApplyTo.auto,
                          label: Text('Settle all'),
                        ),
                    ];
                    if (kinds.length >= 2) {
                      return SegmentedButton<FinancePaymentApplyTo>(
                        segments: kinds,
                        selected: {_applyTo},
                        onSelectionChanged: (s) => _selectKind(s.first, asOf),
                        style: ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return context.warningColor;
                            }
                            return context.textSecondary;
                          }),
                        ),
                      );
                    }
                    if (asOf.principalCleared) {
                      return Text(
                        'Collect pending interest',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: context.warningColor,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  _kindHint(asOf),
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
                    if (_applyTo == FinancePaymentApplyTo.interest &&
                        interestDue > 0.005)
                      AppChip(
                        label:
                            'Interest ${widget.money.formatTrim(interestDue)}',
                        dense: true,
                        selected: typed == interestDue,
                        color: context.warningColor,
                        onTap: () => _fillAmount(interestDue),
                      ),
                    if (_applyTo == FinancePaymentApplyTo.principal &&
                        principalLeft > 0.005)
                      AppChip(
                        label:
                            'Principal ${widget.money.formatTrim(principalLeft)}',
                        dense: true,
                        selected: typed == principalLeft,
                        color: context.warningColor,
                        onTap: () => _fillAmount(principalLeft),
                      ),
                    if (_applyTo == FinancePaymentApplyTo.auto && payable > 0)
                      AppChip(
                        label:
                            'Pay in full ${widget.money.formatTrim(payable)}',
                        dense: true,
                        selected: typed == payable,
                        color: context.warningColor,
                        onTap: () => _fillAmount(payable),
                      ),
                    if (_applyTo == FinancePaymentApplyTo.auto)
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
                labelText: switch (_applyTo) {
                  FinancePaymentApplyTo.principal => 'Principal paid',
                  FinancePaymentApplyTo.interest => 'Interest paid',
                  FinancePaymentApplyTo.auto => 'Amount paid',
                },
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
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                          preview.principalAfter <= 0.005
                              ? 'Interest left to collect'
                              : 'Interest still due',
                          widget.money.format(preview.unpaidInterestAfter),
                        ),
                      if (preview.principalAfter <= 0.005 &&
                          preview.unpaidInterestAfter > 0.005)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Principal will be cleared. Interest stops here — only the pending interest remains.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.warningColor,
                                  height: 1.35,
                                ),
                          ),
                        ),
                      if (preview.principalAfter <= 0.005 &&
                          preview.unpaidInterestAfter <= 0.005)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'This settles the finance in full.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.inflowColor,
                                  height: 1.35,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              AnimatedButton(
                label: _saving ? 'Saving…' : 'Save payment',
                color: context.warningColor,
                isLoading: _saving,
                onPressed: _saving
                    ? null
                    : () async {
                        final amount = double.tryParse(
                          _amountController.text.trim(),
                        );
                        if (amount == null || amount <= 0) {
                          await AppDialogManager.error(
                            context,
                            title: 'Invalid Amount',
                          );
                          return;
                        }
                        setState(() => _saving = true);
                        final ok = await ref
                            .read(lendControllerProvider.notifier)
                            .recordReducingBalancePayment(
                              widget.record,
                              paidAmount: amount,
                              paidDate: _paidDate,
                              note: _noteController.text.trim(),
                              applyTo: _applyTo,
                            );
                        if (!context.mounted) return;
                        if (ok) {
                          Navigator.pop(context);
                          if (!context.mounted) return;
                          await AppDialogManager.success(
                            context,
                            title: 'Payment Recorded',
                          );
                        } else {
                          setState(() => _saving = false);
                          await AppDialogManager.error(
                            context,
                            title: 'Payment Failed',
                          );
                        }
                      },
              ),
              AppGap.md,
            ],
          ),
        ),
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
