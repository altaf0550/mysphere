import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/lend_list_entries.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

/// Month the Coming up screen describes.
///
/// Home already tracks the month the user is looking at
/// (`selectedMonthProvider`). Coming up is the next calendar month after that
/// selection, so browsing August shows September — not “next month” from the
/// clock. Callers that have no selected month should pass
/// `DateTime(DateTime.now().year, DateTime.now().month)`.
DateTime forecastMonthAfter(DateTime anchorMonth) {
  return DateTime(anchorMonth.year, anchorMonth.month + 1);
}

/// Three calendar months immediately before [forecastMonth].
///
/// October’s lookback is July, August, and September. The forecast month
/// itself is never included. The newest lookback month may still be open;
/// transactions already recorded there still count. That is what makes a rent
/// payment logged this month predict next month.
List<DateTime> repeatLookbackMonths(DateTime forecastMonth) {
  return [
    for (var offset = 3; offset >= 1; offset--)
      DateTime(forecastMonth.year, forecastMonth.month - offset),
  ];
}

/// Live unpaid card statement’s next due date.
///
/// Same rule as [CreditCard.nextDueDate]: this month’s due day, or next
/// month’s when that day has already passed. Kept here so the forecast does
/// not depend on credit-card presentation code.
DateTime statementNextDueDate({required int dueDay, required DateTime from}) {
  final day = dueDay.clamp(1, 28);
  final today = DateTime(from.year, from.month, from.day);
  var candidate = DateTime(from.year, from.month, day);
  if (candidate.isBefore(today)) {
    candidate = DateTime(from.year, from.month + 1, day);
  }
  return candidate;
}

/// True when two amounts are within about 10% of each other.
bool amountsWithinTenPercent(double amount, double basis) {
  final scale = basis.abs();
  if (scale <= 0.005) return amount.abs() <= 0.005;
  return (amount - basis).abs() <= scale * 0.10 + 0.009;
}

class ComingUpCardBill {
  const ComingUpCardBill({
    required this.id,
    required this.name,
    required this.dueDay,
    required this.statementDueAmount,
  });

  final String id;
  final String name;
  final int dueDay;
  final double statementDueAmount;
}

class ComingUpSip {
  const ComingUpSip({
    required this.id,
    required this.name,
    required this.monthlyAmount,
    this.payDay,
    this.startDate,
  });

  final String id;
  final String name;
  final double monthlyAmount;
  final int? payDay;
  final DateTime? startDate;
}

class ComingUpSources {
  const ComingUpSources({
    required this.anchorMonth,
    required this.records,
    required this.transactions,
    this.cardBills = const [],
    this.sips = const [],
    this.cardBillPaymentTransactionIds = const {},
    this.now,
  });

  /// Month the user is looking at. The forecast is the month after this.
  final DateTime anchorMonth;
  final List<LendRecord> records;
  final List<Transaction> transactions;
  final List<ComingUpCardBill> cardBills;
  final List<ComingUpSip> sips;

  /// Salary/UPI/bank transactions that are credit-card bill payments.
  final Set<String> cardBillPaymentTransactionIds;
  final DateTime? now;
}

class ComingUpLine {
  const ComingUpLine({
    required this.id,
    required this.person,
    required this.item,
    required this.amount,
    required this.dueDate,
  });

  final String id;
  final String person;
  final String item;
  final double amount;
  final DateTime dueDate;

  int get dueDay => dueDate.day;
}

class ComingUpPassThrough {
  const ComingUpPassThrough({
    required this.id,
    required this.collectFrom,
    required this.payTo,
    required this.item,
    required this.collectAmount,
    required this.payAmount,
    this.collectDue,
    this.payDue,
  });

  final String id;
  final String collectFrom;
  final String payTo;
  final String item;
  final double collectAmount;
  final double payAmount;
  final DateTime? collectDue;
  final DateTime? payDue;

  double get net => _money(collectAmount - payAmount);
}

class ComingUpLikelyExpense {
  const ComingUpLikelyExpense({
    required this.categoryId,
    required this.title,
    required this.amount,
    required this.monthsSeen,
  });

  final String categoryId;
  final String title;
  final double amount;
  final int monthsSeen;
}

enum ComingUpExtraKind { cardStatement, sip }

class ComingUpExtra {
  const ComingUpExtra({
    required this.id,
    required this.kind,
    required this.title,
    required this.amount,
    this.dueDay,
  });

  final String id;
  final ComingUpExtraKind kind;
  final String title;
  final double amount;
  final int? dueDay;
}

class ComingUpForecast {
  const ComingUpForecast({
    required this.month,
    required this.youPay,
    required this.comesToYou,
    required this.passThrough,
    required this.likelyExpenses,
    required this.calendar,
  });

  final DateTime month;
  final List<ComingUpLine> youPay;
  final List<ComingUpLine> comesToYou;
  final List<ComingUpPassThrough> passThrough;
  final List<ComingUpLikelyExpense> likelyExpenses;
  final List<ComingUpExtra> calendar;

  double get youPayTotal => youPay.fold(0.0, (sum, line) => sum + line.amount);

  double get comesInTotal =>
      comesToYou.fold(0.0, (sum, line) => sum + line.amount);

  double get passThroughCollect =>
      passThrough.fold(0.0, (sum, row) => sum + row.collectAmount);

  double get passThroughPay =>
      passThrough.fold(0.0, (sum, row) => sum + row.payAmount);

  double get passThroughNet => _money(passThroughCollect - passThroughPay);

  /// Money moving through you. Uses the amount you pay onward when there is
  /// one, otherwise the amount you still need to collect. This is not added
  /// into [youPayTotal] or [comesInTotal].
  double get passThroughTotal => passThrough.fold(0.0, (sum, row) {
    final flow = row.payAmount > 0.005 ? row.payAmount : row.collectAmount;
    return sum + flow;
  });
}

/// Pure forecast. No Firebase, clock is only used for card due dates via [ComingUpSources.now].
///
/// Goals are omitted on purpose. Sinking funds store a target and
/// contributions, not a monthly amount. A derived “per month until the date”
/// pace is not a saved obligation, so it is not shown.
ComingUpForecast buildComingUpForecast(ComingUpSources sources) {
  final month = forecastMonthAfter(sources.anchorMonth);
  final entries = groupLinkedLendRecords(sources.records);
  final youPay = <ComingUpLine>[];
  final comesToYou = <ComingUpLine>[];
  final passThrough = <ComingUpPassThrough>[];

  for (final entry in entries) {
    final vendor = entry.linkedVendor;
    if (vendor != null) {
      final collect = _duesInMonth(entry.record, month);
      final pay = _duesInMonth(vendor, month);
      final collectAmount = _sumDues(collect);
      final payAmount = _sumDues(pay);
      if (collectAmount <= 0.005 && payAmount <= 0.005) continue;
      final item = _itemLabel(entry.record) ?? _itemLabel(vendor) ?? 'EMI';
      passThrough.add(
        ComingUpPassThrough(
          id: entry.record.uuid,
          collectFrom: entry.record.personName,
          payTo: vendor.personName,
          item: item,
          collectAmount: collectAmount,
          payAmount: payAmount,
          collectDue: _earliestDue(collect),
          payDue: _earliestDue(pay),
        ),
      );
      continue;
    }

    final record = entry.record;
    final lines = [
      for (final due in _duesInMonth(record, month))
        ComingUpLine(
          id: due.id,
          person: record.personName,
          item: due.item,
          amount: due.amount,
          dueDate: due.dueDate,
        ),
    ];
    // Card EMIs are paid with the statement, so they are not a second you-pay.
    if (record.isLent) {
      comesToYou.addAll(lines);
    } else if (!record.hasLinkedCard) {
      youPay.addAll(lines);
    }
  }

  youPay.sort(_byDueThenPerson);
  comesToYou.sort(_byDueThenPerson);
  passThrough.sort((a, b) {
    final aDue = a.collectDue ?? a.payDue ?? DateTime(month.year, month.month);
    final bDue = b.collectDue ?? b.payDue ?? DateTime(month.year, month.month);
    final byDate = aDue.compareTo(bDue);
    if (byDate != 0) return byDate;
    return a.collectFrom.toLowerCase().compareTo(b.collectFrom.toLowerCase());
  });

  return ComingUpForecast(
    month: month,
    youPay: youPay,
    comesToYou: comesToYou,
    passThrough: passThrough,
    likelyExpenses: _likelyExpenses(
      transactions: sources.transactions,
      forecastMonth: month,
      cardBillPaymentIds: sources.cardBillPaymentTransactionIds,
    ),
    calendar: [
      ..._cardRows(
        bills: sources.cardBills,
        month: month,
        now: sources.now ?? DateTime.now(),
      ),
      ..._sipRows(sips: sources.sips, month: month),
    ],
  );
}

class _Due {
  const _Due({
    required this.id,
    required this.item,
    required this.amount,
    required this.dueDate,
  });

  final String id;
  final String item;
  final double amount;
  final DateTime dueDate;
}

List<_Due> _duesInMonth(LendRecord record, DateTime month) {
  if (record.status == LendStatus.settled) return const [];

  if (record.installments.isNotEmpty &&
      (record.isEmi || record.isCardPurchase)) {
    return [
      for (final emi in record.installments)
        if (_inMonth(emi.dueDate, month) && !emi.isPaid && emi.balance > 0.005)
          _Due(
            id: '${record.uuid}-emi-${emi.number}',
            item: _installmentItem(record, 'EMI ${emi.number}'),
            amount: _money(emi.balance),
            dueDate: emi.dueDate,
          ),
    ];
  }

  if (record.hasFinanceSchedule) {
    return [
      for (final entry in record.financeInstallments)
        if (_inMonth(entry.dueDate, month) && !entry.isPaid)
          if ((entry.needToPay - entry.paidAmount) > 0.005)
            _Due(
              id: '${record.uuid}-fin-${entry.number}',
              item: _installmentItem(record, 'Finance ${entry.number}'),
              amount: _money(entry.needToPay - entry.paidAmount),
              dueDate: entry.dueDate,
            ),
    ];
  }

  if (record.usesReducingBalance) {
    final ledger = record.financeLedger;
    final next = ledger?.nextInterestDueDate;
    if (ledger == null || next == null || !_inMonth(next, month)) {
      return const [];
    }
    var interest = (ledger.unpaidInterest + ledger.accruedInterest).clamp(
      0.0,
      double.infinity,
    );
    if (interest <= 0.005 &&
        ledger.outstandingPrincipal > 0 &&
        record.interestRatePerHundred != null) {
      interest =
          ledger.outstandingPrincipal * (record.interestRatePerHundred! / 100);
    }
    if (interest <= 0.005) return const [];
    return [
      _Due(
        id: '${record.uuid}-interest',
        item: _installmentItem(record, 'Interest'),
        amount: _money(interest),
        dueDate: next,
      ),
    ];
  }

  if (record.kind != LendRecordKind.cash &&
      record.kind != LendRecordKind.cardPurchase) {
    return const [];
  }
  final due = record.dueDate;
  if (due == null || !_inMonth(due, month)) return const [];
  if (record.remaining <= 0.005) return const [];
  final fallback = record.kind == LendRecordKind.cash ? 'Cash' : 'Card';
  return [
    _Due(
      id: record.uuid,
      item: _installmentItem(record, fallback),
      amount: _money(record.remaining),
      dueDate: due,
    ),
  ];
}

String _installmentItem(LendRecord record, String fallback) {
  return _itemLabel(record) ?? fallback;
}

String? _itemLabel(LendRecord record) {
  final item = record.itemName?.trim();
  if (item != null && item.isNotEmpty) return item;
  return null;
}

double _sumDues(List<_Due> dues) =>
    _money(dues.fold(0.0, (sum, due) => sum + due.amount));

DateTime? _earliestDue(List<_Due> dues) {
  if (dues.isEmpty) return null;
  var earliest = dues.first.dueDate;
  for (final due in dues.skip(1)) {
    if (due.dueDate.isBefore(earliest)) earliest = due.dueDate;
  }
  return earliest;
}

int _byDueThenPerson(ComingUpLine a, ComingUpLine b) {
  final byDate = a.dueDate.compareTo(b.dueDate);
  if (byDate != 0) return byDate;
  return a.person.toLowerCase().compareTo(b.person.toLowerCase());
}

List<ComingUpLikelyExpense> _likelyExpenses({
  required List<Transaction> transactions,
  required DateTime forecastMonth,
  required Set<String> cardBillPaymentIds,
}) {
  final months = repeatLookbackMonths(forecastMonth);
  final byKey = <String, List<_MonthSpend>>{};

  for (final txn in transactions) {
    if (!_countsAsSalarySpend(txn, cardBillPaymentIds)) continue;
    DateTime? month;
    for (final candidate in months) {
      if (_inMonth(txn.date, candidate)) {
        month = candidate;
        break;
      }
    }
    if (month == null) continue;

    final title = _normalizeTitle(txn.title);
    if (title.isEmpty) continue;
    final key = '${txn.categoryId}|$title';
    final display = txn.title.trim();
    final bucket = byKey.putIfAbsent(key, () => []);
    final index = bucket.indexWhere((row) => _inMonth(row.month, month!));
    if (index == -1) {
      bucket.add(
        _MonthSpend(
          month: month,
          amount: txn.amount,
          displayTitle: display,
          latestDate: txn.date,
        ),
      );
    } else {
      final existing = bucket[index];
      final newer = !txn.date.isBefore(existing.latestDate);
      bucket[index] = _MonthSpend(
        month: existing.month,
        amount: existing.amount + txn.amount,
        displayTitle: newer ? display : existing.displayTitle,
        latestDate: newer ? txn.date : existing.latestDate,
      );
    }
  }

  final predicted = <ComingUpLikelyExpense>[];
  for (final entry in byKey.entries) {
    final monthly = [...entry.value]
      ..sort((a, b) => a.month.compareTo(b.month));
    if (monthly.length < 2) continue;

    final overallMedian = _median([for (final row in monthly) row.amount]);
    final similar = [
      for (final row in monthly)
        if (amountsWithinTenPercent(row.amount, overallMedian)) row,
    ];
    if (similar.length < 2) continue;

    final median = _median([for (final row in similar) row.amount]);
    final latest = monthly.last;
    final useLatest = amountsWithinTenPercent(latest.amount, median);
    final amount = useLatest ? latest.amount : median;
    if (amount <= 0.005) continue;

    final titleSource = useLatest
        ? latest
        : similar.reduce((a, b) => a.latestDate.isAfter(b.latestDate) ? a : b);
    final categoryId = entry.key.split('|').first;
    predicted.add(
      ComingUpLikelyExpense(
        categoryId: categoryId,
        title: titleSource.displayTitle,
        amount: _money(amount),
        monthsSeen: similar.length,
      ),
    );
  }

  predicted.sort((a, b) => b.amount.compareTo(a.amount));
  return predicted;
}

bool _countsAsSalarySpend(Transaction txn, Set<String> cardBillPaymentIds) {
  if (txn.type != TransactionType.expense) return false;
  if (txn.paymentMethod == PaymentMethod.card) return false;
  if (txn.spendFrom == SpendFrom.passThrough) return false;
  if (txn.spendFrom == SpendFrom.savings) return false;
  if (cardBillPaymentIds.contains(txn.uuid)) return false;
  // EMI repayments and SIP debits are already scheduled above. Predicting
  // them again would show the same money twice.
  final lendId = txn.lendRecordId;
  if (lendId != null && lendId.isNotEmpty) return false;
  final investmentId = txn.investmentId;
  if (investmentId != null && investmentId.isNotEmpty) return false;
  return txn.spendFrom == SpendFrom.salary;
}

List<ComingUpExtra> _cardRows({
  required List<ComingUpCardBill> bills,
  required DateTime month,
  required DateTime now,
}) {
  final rows = <ComingUpExtra>[];
  for (final bill in bills) {
    if (bill.statementDueAmount <= 0.005) continue;
    if (bill.dueDay < 1) continue;
    final due = statementNextDueDate(dueDay: bill.dueDay, from: now);
    if (!_inMonth(due, month)) continue;
    rows.add(
      ComingUpExtra(
        id: bill.id,
        kind: ComingUpExtraKind.cardStatement,
        title: bill.name,
        amount: _money(bill.statementDueAmount),
        dueDay: due.day,
      ),
    );
  }
  rows.sort((a, b) => (a.dueDay ?? 99).compareTo(b.dueDay ?? 99));
  return rows;
}

List<ComingUpExtra> _sipRows({
  required List<ComingUpSip> sips,
  required DateTime month,
}) {
  final rows = <ComingUpExtra>[];
  final forecast = DateTime(month.year, month.month);
  for (final sip in sips) {
    if (sip.monthlyAmount <= 0.005) continue;
    final start = sip.startDate;
    if (start != null) {
      final startMonth = DateTime(start.year, start.month);
      if (startMonth.isAfter(forecast)) continue;
      final payDay = sip.payDay;
      if (startMonth == forecast && payDay != null && payDay < start.day) {
        continue;
      }
    }
    final payDay = sip.payDay;
    rows.add(
      ComingUpExtra(
        id: sip.id,
        kind: ComingUpExtraKind.sip,
        title: sip.name,
        amount: _money(sip.monthlyAmount),
        dueDay: payDay != null && payDay >= 1 ? payDay.clamp(1, 28) : null,
      ),
    );
  }
  rows.sort((a, b) => (a.dueDay ?? 99).compareTo(b.dueDay ?? 99));
  return rows;
}

class _MonthSpend {
  const _MonthSpend({
    required this.month,
    required this.amount,
    required this.displayTitle,
    required this.latestDate,
  });

  final DateTime month;
  final double amount;
  final String displayTitle;
  final DateTime latestDate;
}

bool _inMonth(DateTime date, DateTime month) =>
    date.year == month.year && date.month == month.month;

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) / 2;
}

String _normalizeTitle(String title) =>
    title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

double _money(double value) => (value * 100).round() / 100.0;
