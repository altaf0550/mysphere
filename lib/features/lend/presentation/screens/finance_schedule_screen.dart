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
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';

class FinanceScheduleScreen extends ConsumerWidget {
  const FinanceScheduleScreen({super.key, required this.recordUuid});

  final String recordUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(lendRecordsProvider);
    return records.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $e')),
      ),
      data: (list) {
        final record = list.cast<LendRecord?>().firstWhere(
              (r) => r?.uuid == recordUuid,
              orElse: () => null,
            );
        if (record == null || !record.hasFinanceSchedule) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Finance schedule not found')),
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
    final next = record.nextDueFinanceInstallment;
    return Scaffold(
      appBar: AppBar(
        title: Text(record.itemName ?? 'Finance Schedule'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.close),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Finance',
            onPressed: () async {
              final deleted =
                  await showLendRecordSheet(context, ref, record: record);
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
                    'This finance record and its schedule will be removed permanently.',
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
                await AppDialogManager.error(
                  context,
                  title: 'Delete Failed',
                );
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
                Text(record.personName,
                    style: Theme.of(context).textTheme.titleMedium),
                if (record.itemName != null) ...[
                  const SizedBox(height: 4),
                  Text(record.itemName!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          )),
                ],
                const SizedBox(height: 10),
                Text(
                  financeRepaymentStyleLabel(
                    record.financeRepaymentStyle!,
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.warningColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                _moneyRow(context, 'Principal', money.format(record.principalAmount ?? 0)),
                _moneyRow(context, 'Interest Rate', '${record.interestRatePerHundred ?? 0} per ₹100 / month'),
                _moneyRow(context, 'Remaining', money.format(record.remaining)),
                if (next != null)
                  _moneyRow(context, 'Next Due', '${AppDateUtils.full(next.dueDate)} · ${money.format(next.needToPay)}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Payment Schedule',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ...record.financeInstallments.map(
            (entry) => _FinanceRow(
              entry: entry,
              money: money,
              onTap: () => _showPaymentSheet(context, ref, entry),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    FinanceInstallment entry,
  ) async {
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
            _moneyRow(context, 'Interest Due', ref.read(currencyFormatterProvider).format(entry.interestDue)),
            _moneyRow(context, 'Principal Due', ref.read(currencyFormatterProvider).format(entry.principalDue)),
            _moneyRow(context, 'Need to Pay', ref.read(currencyFormatterProvider).format(entry.needToPay)),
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

  Widget _moneyRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  )),
          Text(value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  )),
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
                  Text('Entry ${entry.number}',
                      style: Theme.of(context).textTheme.titleSmall),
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
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Interest ${money.format(entry.interestDue)} · Principal ${money.format(entry.principalDue)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Need ${money.format(entry.needToPay)} · Paid ${money.format(entry.paidAmount)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
