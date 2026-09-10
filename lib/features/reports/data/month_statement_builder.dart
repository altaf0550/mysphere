import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/reports/domain/month_statement.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

class MonthStatementBuilder {
  const MonthStatementBuilder();

  MonthStatement build({
    required DateTime month,
    required String ownerName,
    required String currencyCode,
    required List<Transaction> transactions,
  }) {
    final start = AppDateUtils.startOfMonth(month);
    final monthEnd = DateTime(month.year, month.month + 1);
    final inMonth =
        transactions.where((t) {
          return !t.date.isBefore(start) && t.date.isBefore(monthEnd);
        }).toList()..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          if (byDate != 0) return byDate;
          return a.uuid.compareTo(b.uuid);
        });

    final lines = <MonthStatementLine>[];
    var balance = 0.0;
    var credit = 0.0;
    var debit = 0.0;
    for (final t in inMonth) {
      final inAmt = t.isIncome ? t.amount : 0.0;
      final outAmt = t.isIncome ? 0.0 : t.amount;
      credit += inAmt;
      debit += outAmt;
      balance += inAmt - outAmt;
      lines.add(
        MonthStatementLine(
          date: t.date,
          title: t.title,
          method: paymentMethodLabel(t.paymentMethod),
          credit: inAmt,
          debit: outAmt,
          balance: balance,
          isIncome: t.isIncome,
        ),
      );
    }

    final lastTxn = inMonth.isEmpty ? start : inMonth.last.date;
    return MonthStatement(
      month: start,
      generatedAt: DateTime.now(),
      ownerName: ownerName,
      currencyCode: currencyCode,
      periodStart: start,
      periodEnd: DateTime(lastTxn.year, lastTxn.month, lastTxn.day),
      lines: lines,
      totalCredit: credit,
      totalDebit: debit,
      closingBalance: balance,
    );
  }
}
