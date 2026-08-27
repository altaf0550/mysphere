import 'package:mysphere/core/utils/date_utils.dart';

class MonthStatementLine {
  const MonthStatementLine({
    required this.date,
    required this.title,
    required this.method,
    required this.credit,
    required this.debit,
    required this.balance,
    required this.isIncome,
  });

  final DateTime date;
  final String title;
  final String method;
  final double credit;
  final double debit;
  final double balance;
  final bool isIncome;
}

class MonthStatement {
  const MonthStatement({
    required this.month,
    required this.generatedAt,
    required this.ownerName,
    required this.currencyCode,
    required this.periodStart,
    required this.periodEnd,
    required this.lines,
    required this.totalCredit,
    required this.totalDebit,
    required this.closingBalance,
  });

  final DateTime month;
  final DateTime generatedAt;
  final String ownerName;
  final String currencyCode;
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<MonthStatementLine> lines;
  final double totalCredit;
  final double totalDebit;
  final double closingBalance;

  bool get isClosed => AppDateUtils.isMonthClosed(month);

  String get fileStem {
    final y = month.year.toString().padLeft(4, '0');
    final m = month.month.toString().padLeft(2, '0');
    return 'MySphere_Statement_$y-$m';
  }
}
