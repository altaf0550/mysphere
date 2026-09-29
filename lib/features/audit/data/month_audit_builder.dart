import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/audit/domain/month_audit.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

class MonthAuditBuilder {
  const MonthAuditBuilder();

  MonthAudit build({
    required DateTime month,
    required String ownerName,
    required String currencyCode,
    required DashboardSummary summary,
    required List<Transaction> transactions,
    required List<LendRecord> lends,
    required List<CreditCard> cards,
    required List<CreditCardActivity> activities,
  }) {
    final start = AppDateUtils.startOfMonth(month);
    final end = DateTime(month.year, month.month + 1);
    bool inMonth(DateTime date) => !date.isBefore(start) && date.isBefore(end);

    final monthTxns = transactions.where((t) => inMonth(t.date)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final incomeLines = <MonthAuditLine>[
      MonthAuditLine(label: 'Salary', amount: summary.salaryIncome),
      MonthAuditLine(
        label: 'Received (paid off to me)',
        amount: summary.lentReceivedThisMonth,
      ),
      if (summary.otherIncome > 0)
        MonthAuditLine(label: 'Other income', amount: summary.otherIncome),
    ];
    final outflowLines = <MonthAuditLine>[
      MonthAuditLine(label: 'Spend', amount: summary.totalExpense),
      MonthAuditLine(
        label: 'Card bills',
        amount: summary.cardBillsPaidThisMonth,
      ),
      MonthAuditLine(label: 'Given', amount: summary.lentOutThisMonth),
      MonthAuditLine(label: 'Debt I paid', amount: summary.debtPaidThisMonth),
      MonthAuditLine(label: 'Invested', amount: summary.investmentOutflow),
      MonthAuditLine(label: 'Goals', amount: summary.sinkingOutflow),
    ];

    final owedToMeLines = <MonthAuditLine>[];
    final iOweLines = <MonthAuditLine>[];
    final settledLines = <MonthAuditLine>[];
    for (final l in lends) {
      final remaining = (l.totalAmount - l.paidAmount).clamp(
        0.0,
        double.infinity,
      );
      final title = _lendTitle(l);
      final detail =
          '${lendKindLabel(l.kind)} · ${l.isLent ? 'Owes you' : 'You owe'}';
      if (l.status == LendStatus.settled) {
        final settledThisMonth = _settledThisMonth(l, monthTxns, inMonth);
        if (settledThisMonth) {
          settledLines.add(
            MonthAuditLine(
              label: title,
              amount: l.totalAmount,
              detail: l.isLent ? 'Paid off to you' : 'You paid off',
            ),
          );
        }
        continue;
      }
      if (l.isLent) {
        owedToMeLines.add(
          MonthAuditLine(
            label: title,
            amount: remaining,
            detail:
                '$detail · paid ${_n(l.paidAmount)} of ${_n(l.totalAmount)}',
          ),
        );
      } else {
        iOweLines.add(
          MonthAuditLine(
            label: title,
            amount: remaining,
            detail:
                '$detail · paid ${_n(l.paidAmount)} of ${_n(l.totalAmount)}',
          ),
        );
      }
    }

    final cardById = {for (final c in cards) c.uuid: c};
    final cardLines = cards
        .map(
          (c) => MonthAuditLine(
            label: c.displayName,
            amount: c.outstandingBalance,
            detail: c.statementDueAmount > 0
                ? 'Statement due ${_n(c.statementDueAmount)}'
                : 'No statement due',
          ),
        )
        .toList();

    final cashDrawLines = <MonthAuditLine>[];
    final billPayLines = <MonthAuditLine>[];
    var cashDrawTotal = 0.0;
    var cashDrawFees = 0.0;
    for (final a in activities) {
      if (!inMonth(a.date)) continue;
      final card = cardById[a.cardId]?.displayName ?? 'Card';
      if (a.type == CreditCardActivityType.cashDraw) {
        cashDrawTotal += a.amount;
        cashDrawFees += a.feeAmount;
        cashDrawLines.add(
          MonthAuditLine(
            label: '$card · ${a.title}',
            amount: a.amount,
            detail: a.feeAmount > 0
                ? 'Fee ${_n(a.feeAmount)} · cash into bank, not booked as In'
                : 'Cash into bank, not booked as In',
          ),
        );
      } else if (a.type == CreditCardActivityType.payment) {
        final userSpend = a.userSpendAmount ?? a.amount;
        final passThrough = a.amount - userSpend;
        billPayLines.add(
          MonthAuditLine(
            label: '$card · ${a.title}',
            amount: userSpend,
            detail: passThrough > 0.005
                ? 'Your part of the statement. ${_n(passThrough)} is pass-through.'
                : a.linkedTransactionUuid == null
                ? 'Card payment'
                : 'Linked to a salary expense',
          ),
        );
      }
    }

    final txnRows = monthTxns.map((t) {
      return MonthAuditTxn(
        date: t.date,
        title: t.title,
        amount: t.amount,
        isIncome: t.isIncome,
        method: paymentMethodLabel(t.paymentMethod),
        bucket: _txnBucket(t),
      );
    }).toList();

    final notes = <String>[
      if (!AppDateUtils.isMonthClosed(month))
        'This month has not closed yet. The PDF is a live snapshot, labeled to close on ${AppDateUtils.lastDayLabel(month)}.',
      if (cashDrawTotal > 0)
        'Card cash / rent draws of ${_n(cashDrawTotal)} (fees ${_n(cashDrawFees)}) raised card outstanding but were not booked as income into the bank.',
      if (summary.lentReceivedThisMonth > 0)
        'Received is money people paid you back this month (cash, EMI, or finance).',
    ];

    return MonthAudit(
      month: start,
      generatedAt: DateTime.now(),
      ownerName: ownerName,
      currencyCode: currencyCode,
      salaryIncome: summary.salaryIncome,
      received: summary.lentReceivedThisMonth,
      otherIncome: summary.otherIncome,
      totalIncome: summary.totalIncome,
      spend: summary.totalExpense,
      cardBills: summary.cardBillsPaidThisMonth,
      given: summary.lentOutThisMonth,
      debtPaid: summary.debtPaidThisMonth,
      invested: summary.investmentOutflow,
      goals: summary.sinkingOutflow,
      totalOutflow: summary.totalOutflow,
      available: summary.available,
      owedToMe: summary.totalLentOwed,
      iOwe: summary.totalBorrowedOwed,
      incomeLines: incomeLines,
      outflowLines: outflowLines,
      owedToMeLines: owedToMeLines,
      iOweLines: iOweLines,
      settledLines: settledLines,
      cardLines: cardLines,
      cashDrawLines: cashDrawLines,
      billPayLines: billPayLines,
      transactions: txnRows,
      notes: notes,
    );
  }

  String _lendTitle(LendRecord l) {
    final item = l.itemName?.trim();
    if (item != null && item.isNotEmpty) {
      return '${l.personName} · $item';
    }
    return l.personName;
  }

  bool _settledThisMonth(
    LendRecord record,
    List<Transaction> monthTxns,
    bool Function(DateTime) inMonth,
  ) {
    for (final t in monthTxns) {
      if (t.lendRecordId == record.uuid) return true;
    }
    if (record.hasEmiSchedule) {
      for (final e in record.installments) {
        if (e.paidDate != null && inMonth(e.paidDate!)) return true;
      }
    }
    if (record.hasFinanceSchedule) {
      for (final e in record.financeInstallments) {
        if (e.paidDate != null && inMonth(e.paidDate!)) return true;
      }
    }
    if (record.usesReducingBalance) {
      for (final p in record.financePayments) {
        if (inMonth(p.date)) return true;
      }
    }
    return inMonth(record.date);
  }

  String _txnBucket(Transaction t) {
    if (t.isIncome) {
      if (t.categoryId == 'salary') return 'Salary';
      if (t.lendRecordId != null && t.lendRecordId!.isNotEmpty) {
        if (t.title.toLowerCase().startsWith('taken')) return 'Taken';
        return 'Received';
      }
      return t.category?.name ?? 'Income';
    }
    if (t.paymentMethod == PaymentMethod.card) return 'Card swipe';
    if (t.spendFrom == SpendFrom.passThrough) return 'Pass-through';
    if (t.spendFrom == SpendFrom.savings) return 'From savings';
    if (t.investmentId != null && t.investmentId!.isNotEmpty) return 'Invested';
    if (t.lendRecordId != null && t.lendRecordId!.isNotEmpty) {
      if (t.title.toLowerCase().startsWith('given')) return 'Given';
      return 'Debt paid';
    }
    return t.category?.name ?? 'Spend';
  }

  String _n(double amount) => amount.toStringAsFixed(2);
}
