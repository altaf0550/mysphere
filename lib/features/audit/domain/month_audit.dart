import 'package:mysphere/core/utils/date_utils.dart';

class MonthAuditLine {
  const MonthAuditLine({
    required this.label,
    required this.amount,
    this.detail,
  });

  final String label;
  final double amount;
  final String? detail;
}

class MonthAuditTxn {
  const MonthAuditTxn({
    required this.date,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.method,
    required this.bucket,
  });

  final DateTime date;
  final String title;
  final double amount;
  final bool isIncome;
  final String method;
  final String bucket;
}

class MonthAudit {
  const MonthAudit({
    required this.month,
    required this.generatedAt,
    required this.ownerName,
    required this.currencyCode,
    required this.salaryIncome,
    required this.received,
    required this.otherIncome,
    required this.totalIncome,
    required this.spend,
    required this.cardBills,
    required this.given,
    required this.debtPaid,
    required this.invested,
    required this.goals,
    required this.totalOutflow,
    required this.available,
    required this.owedToMe,
    required this.iOwe,
    required this.incomeLines,
    required this.outflowLines,
    required this.owedToMeLines,
    required this.iOweLines,
    required this.settledLines,
    required this.cardLines,
    required this.cashDrawLines,
    required this.billPayLines,
    required this.transactions,
    required this.notes,
  });

  final DateTime month;
  final DateTime generatedAt;
  final String ownerName;
  final String currencyCode;

  final double salaryIncome;
  final double received;
  final double otherIncome;
  final double totalIncome;
  final double spend;
  final double cardBills;
  final double given;
  final double debtPaid;
  final double invested;
  final double goals;
  final double totalOutflow;
  final double available;
  final double owedToMe;
  final double iOwe;

  final List<MonthAuditLine> incomeLines;
  final List<MonthAuditLine> outflowLines;
  final List<MonthAuditLine> owedToMeLines;
  final List<MonthAuditLine> iOweLines;
  final List<MonthAuditLine> settledLines;
  final List<MonthAuditLine> cardLines;
  final List<MonthAuditLine> cashDrawLines;
  final List<MonthAuditLine> billPayLines;
  final List<MonthAuditTxn> transactions;
  final List<String> notes;

  DateTime get periodStart => AppDateUtils.startOfMonth(month);
  DateTime get closesOn => AppDateUtils.lastDayOfMonth(month);
  bool get isClosed => AppDateUtils.isMonthClosed(month);

  String get fileStem {
    final y = month.year.toString().padLeft(4, '0');
    final m = month.month.toString().padLeft(2, '0');
    final d = closesOn.day.toString().padLeft(2, '0');
    return 'MySphere_MonthEnd_$y-${m}_$d${_monthShort(month.month)}$y';
  }

  static String _monthShort(int month) {
    const names = [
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
    return names[month - 1];
  }
}
