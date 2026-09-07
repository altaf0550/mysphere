import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

String buildLendReminderMessage(
  LendRecord record, {
  required String Function(double amount) formatMoney,
}) {
  final name = record.personName.trim();
  final lines = <String>[
    'Hi $name,',
    '',
    'Friendly reminder — ${formatMoney(record.remaining)} is still pending.',
  ];

  final item = record.itemName?.trim();
  if (item != null && item.isNotEmpty) {
    lines.add('For: $item');
  }

  final nextEmi = record.nextDueInstallment;
  if (nextEmi != null) {
    final due = nextEmi.balance > 0 ? nextEmi.balance : nextEmi.needToPay;
    lines.add(
      'Next EMI #${nextEmi.number}: ${AppDateUtils.full(nextEmi.dueDate)} · ${formatMoney(due)}',
    );
  }

  final nextFinance = record.nextDueFinanceInstallment;
  if (nextFinance != null) {
    lines.add(
      'Next installment #${nextFinance.number}: ${AppDateUtils.full(nextFinance.dueDate)} · ${formatMoney(nextFinance.needToPay)}',
    );
  }

  final ledger = record.financeLedger;
  if (ledger != null && !ledger.isSettled) {
    lines.add(
      'Outstanding principal: ${formatMoney(ledger.outstandingPrincipal)}',
    );
    final interest = ledger.accruedInterest + ledger.unpaidInterest;
    if (interest > 0) {
      lines.add('Interest due: ${formatMoney(interest)}');
    }
    final nextInterest = ledger.nextInterestDueDate;
    if (nextInterest != null) {
      lines.add('Next interest date: ${AppDateUtils.full(nextInterest)}');
    }
  }

  if (record.dueDate != null && nextEmi == null && nextFinance == null) {
    lines.add('Due: ${AppDateUtils.full(record.dueDate!)}');
  }

  final description = record.description;
  if (description != null) {
    lines.add('');
    lines.add(description);
  }

  lines.add('');
  lines.add('Please settle when you can. Thank you!');
  return lines.join('\n');
}
