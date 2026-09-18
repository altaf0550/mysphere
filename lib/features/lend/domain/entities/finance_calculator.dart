import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';

/// Indian rupee-interest uses a 30-day month:
/// accrued = outstandingPrincipal × (ratePerHundred / 100) × (days / 30).
const int financeDaysPerMonth = 30;

class FinanceSetupResult {
  const FinanceSetupResult({
    required this.principalAmount,
    required this.ratePerHundredPerMonth,
    required this.tenureMonths,
    required this.style,
    required this.monthlyInterestAmount,
    required this.totalInterestAmount,
    required this.totalRepayableAmount,
    required this.schedule,
  });

  final double principalAmount;
  final double ratePerHundredPerMonth;
  final int? tenureMonths;
  final FinanceRepaymentStyle style;
  final double monthlyInterestAmount;
  final double totalInterestAmount;
  final double totalRepayableAmount;
  final List<FinanceInstallment> schedule;

  bool get isOpenEnded => tenureMonths == null || tenureMonths! <= 0;

  bool get usesReducingBalance =>
      style == FinanceRepaymentStyle.reducingBalance;
}

class FinancePaymentAllocation {
  const FinancePaymentAllocation({
    required this.interestPortion,
    required this.principalPortion,
    required this.principalAfter,
    required this.unpaidInterestAfter,
  });

  final double interestPortion;
  final double principalPortion;
  final double principalAfter;
  final double unpaidInterestAfter;
}

class FinanceLedgerSnapshot {
  const FinanceLedgerSnapshot({
    required this.originalPrincipal,
    required this.outstandingPrincipal,
    required this.unpaidInterest,
    required this.accruedInterest,
    required this.accrualDays,
    required this.interestFromDate,
    required this.lastPaymentDate,
    required this.totalPaid,
    required this.interestCollected,
    required this.principalCollected,
    required this.amountDue,
    required this.isSettled,
    required this.payments,
    required this.nextInterestDueDate,
  });

  final double originalPrincipal;
  final double outstandingPrincipal;
  final double unpaidInterest;
  final double accruedInterest;
  final int accrualDays;
  final DateTime interestFromDate;
  final DateTime? lastPaymentDate;
  final double totalPaid;
  final double interestCollected;
  final double principalCollected;
  final double amountDue;
  final bool isSettled;
  final List<FinancePayment> payments;
  final DateTime? nextInterestDueDate;

  bool get principalCleared => outstandingPrincipal <= 0.005;

  bool get interestOnlyRemaining =>
      principalCleared && !isSettled && amountDue > 0.005;

  double get pendingInterest =>
      roundFinanceMoney(unpaidInterest + accruedInterest);
}

double roundFinanceMoney(double value) =>
    double.parse(value.toStringAsFixed(2));

/// Nearest [step] rupees. Used when someone pays a round figure instead of
/// the exact running total.
double roundFinanceToNearest(double value, double step) {
  if (step <= 0) return roundFinanceMoney(value);
  return roundFinanceMoney((value / step).round() * step);
}

/// Suggested round-offs for a payable amount: nearest 100 and 1,000, skipping
/// duplicates of the exact figure or zero.
List<double> financeRoundOffSuggestions(double amountDue) {
  if (amountDue <= 0) return const [];
  final exact = roundFinanceMoney(amountDue);
  final seen = <double>{exact};
  final out = <double>[];
  for (final step in const [100.0, 1000.0]) {
    if (exact < step) continue;
    final rounded = roundFinanceToNearest(exact, step);
    if (rounded <= 0 || !seen.add(rounded)) continue;
    out.add(rounded);
  }
  return out;
}

DateTime financeDateOnly(DateTime date) =>
    DateTime(date.year, date.month, date.day);

int financeAccrualDays(DateTime from, DateTime to) {
  final days = financeDateOnly(to).difference(financeDateOnly(from)).inDays;
  return days < 0 ? 0 : days;
}

/// Interest for [days] on outstanding principal. 30-day month convention.
double financeAccruedInterest({
  required double outstandingPrincipal,
  required double ratePerHundredPerMonth,
  required int days,
}) {
  if (outstandingPrincipal <= 0 || ratePerHundredPerMonth <= 0 || days <= 0) {
    return 0;
  }
  return roundFinanceMoney(
    outstandingPrincipal *
        (ratePerHundredPerMonth / 100) *
        (days / financeDaysPerMonth),
  );
}

FinancePaymentAllocation allocateReducingBalancePayment({
  required double outstandingPrincipal,
  required double unpaidInterest,
  required double newlyAccruedInterest,
  required double paymentAmount,
  FinancePaymentApplyTo applyTo = FinancePaymentApplyTo.auto,
}) {
  if (applyTo == FinancePaymentApplyTo.principal) {
    return allocatePrincipalFirstPayment(
      outstandingPrincipal: outstandingPrincipal,
      unpaidInterest: unpaidInterest,
      newlyAccruedInterest: newlyAccruedInterest,
      paymentAmount: paymentAmount,
    );
  }
  return allocateInterestFirstPayment(
    outstandingPrincipal: outstandingPrincipal,
    unpaidInterest: unpaidInterest,
    newlyAccruedInterest: newlyAccruedInterest,
    paymentAmount: paymentAmount,
  );
}

/// Interest first, leftover to principal. Used for interest receipts and
/// catch-all "any amount" payments.
FinancePaymentAllocation allocateInterestFirstPayment({
  required double outstandingPrincipal,
  required double unpaidInterest,
  required double newlyAccruedInterest,
  required double paymentAmount,
}) {
  final interestDue = roundFinanceMoney(unpaidInterest + newlyAccruedInterest);
  final interestPortion = paymentAmount < interestDue
      ? paymentAmount
      : interestDue;
  final leftover = roundFinanceMoney(paymentAmount - interestPortion);
  final principalPortion = leftover < outstandingPrincipal
      ? leftover
      : outstandingPrincipal;
  return FinancePaymentAllocation(
    interestPortion: roundFinanceMoney(interestPortion),
    principalPortion: roundFinanceMoney(principalPortion),
    principalAfter: roundFinanceMoney(outstandingPrincipal - principalPortion),
    unpaidInterestAfter: roundFinanceMoney(interestDue - interestPortion),
  );
}

/// Principal first. Interest already due stays due unless leftover remains.
/// Paying the whole principal leaves only pending interest — and because
/// principal is then zero, no more interest is calculated.
FinancePaymentAllocation allocatePrincipalFirstPayment({
  required double outstandingPrincipal,
  required double unpaidInterest,
  required double newlyAccruedInterest,
  required double paymentAmount,
}) {
  final interestDue = roundFinanceMoney(unpaidInterest + newlyAccruedInterest);
  final principalPortion = paymentAmount < outstandingPrincipal
      ? paymentAmount
      : outstandingPrincipal;
  final leftover = roundFinanceMoney(paymentAmount - principalPortion);
  final interestPortion = leftover < interestDue ? leftover : interestDue;
  return FinancePaymentAllocation(
    interestPortion: roundFinanceMoney(interestPortion),
    principalPortion: roundFinanceMoney(principalPortion),
    principalAfter: roundFinanceMoney(outstandingPrincipal - principalPortion),
    unpaidInterestAfter: roundFinanceMoney(interestDue - interestPortion),
  );
}

List<FinancePayment> replayFinancePayments({
  required double originalPrincipal,
  required double ratePerHundredPerMonth,
  required DateTime startDate,
  required List<FinancePayment> payments,
}) {
  final sorted = [...payments]
    ..sort((a, b) {
      final byDate = financeDateOnly(a.date).compareTo(financeDateOnly(b.date));
      if (byDate != 0) return byDate;
      return a.uuid.compareTo(b.uuid);
    });

  var principal = originalPrincipal;
  var unpaidInterest = 0.0;
  var cursor = startDate;
  final result = <FinancePayment>[];

  for (final payment in sorted) {
    final days = financeAccrualDays(cursor, payment.date);
    final accrued = financeAccruedInterest(
      outstandingPrincipal: principal,
      ratePerHundredPerMonth: ratePerHundredPerMonth,
      days: days,
    );
    final alloc = allocateReducingBalancePayment(
      outstandingPrincipal: principal,
      unpaidInterest: unpaidInterest,
      newlyAccruedInterest: accrued,
      paymentAmount: payment.amount,
      applyTo: payment.applyTo,
    );
    result.add(
      payment.copyWith(
        interestPortion: alloc.interestPortion,
        principalPortion: alloc.principalPortion,
        principalAfter: alloc.principalAfter,
        unpaidInterestAfter: alloc.unpaidInterestAfter,
      ),
    );
    principal = alloc.principalAfter;
    unpaidInterest = alloc.unpaidInterestAfter;
    cursor = payment.date;
  }
  return result;
}

FinanceLedgerSnapshot snapshotFinanceLedger({
  required double originalPrincipal,
  required double ratePerHundredPerMonth,
  required DateTime startDate,
  required List<FinancePayment> payments,
  DateTime? asOf,
}) {
  final replayed = replayFinancePayments(
    originalPrincipal: originalPrincipal,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    startDate: startDate,
    payments: payments,
  );

  var principal = originalPrincipal;
  var unpaid = 0.0;
  var cursor = startDate;
  var totalPaid = 0.0;
  var interestCollected = 0.0;
  var principalCollected = 0.0;
  DateTime? lastPay;

  for (final payment in replayed) {
    totalPaid += payment.amount;
    interestCollected += payment.interestPortion;
    principalCollected += payment.principalPortion;
    principal = payment.principalAfter;
    unpaid = payment.unpaidInterestAfter;
    cursor = payment.date;
    lastPay = payment.date;
  }

  final now = asOf ?? DateTime.now();
  final days = financeAccrualDays(cursor, now);
  final accrued = financeAccruedInterest(
    outstandingPrincipal: principal,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    days: days,
  );
  final settled = principal <= 0.005 && unpaid <= 0.005 && accrued <= 0.005;

  return FinanceLedgerSnapshot(
    originalPrincipal: originalPrincipal,
    outstandingPrincipal: principal,
    unpaidInterest: unpaid,
    accruedInterest: accrued,
    accrualDays: days,
    interestFromDate: cursor,
    lastPaymentDate: lastPay,
    totalPaid: roundFinanceMoney(totalPaid),
    interestCollected: roundFinanceMoney(interestCollected),
    principalCollected: roundFinanceMoney(principalCollected),
    amountDue: roundFinanceMoney(principal + unpaid + accrued),
    isSettled: settled,
    payments: replayed,
    nextInterestDueDate: settled || principal <= 0.005
        ? null
        : financeAddMonths(cursor, 1),
  );
}

FinanceSetupResult? calculateFinanceSetup({
  required double principalAmount,
  required double ratePerHundredPerMonth,
  int? tenureMonths,
  required FinanceRepaymentStyle style,
  required DateTime startDate,
}) {
  if (principalAmount <= 0 || ratePerHundredPerMonth <= 0) {
    return null;
  }

  final tenure = (tenureMonths != null && tenureMonths > 0)
      ? tenureMonths
      : null;
  final reducing = style == FinanceRepaymentStyle.reducingBalance;
  if (!reducing && tenure == null) return null;

  final monthlyInterest = roundFinanceMoney(
    principalAmount * (ratePerHundredPerMonth / 100),
  );
  final totalInterest = tenure == null
      ? 0.0
      : roundFinanceMoney(monthlyInterest * tenure);
  final schedule = reducing || tenure == null
      ? const <FinanceInstallment>[]
      : buildFinanceSchedule(
          principalAmount: principalAmount,
          ratePerHundredPerMonth: ratePerHundredPerMonth,
          tenureMonths: tenure,
          style: style,
          startDate: startDate,
        );

  return FinanceSetupResult(
    principalAmount: principalAmount,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    tenureMonths: tenure,
    style: style,
    monthlyInterestAmount: monthlyInterest,
    totalInterestAmount: totalInterest,
    totalRepayableAmount: principalAmount + totalInterest,
    schedule: schedule,
  );
}

List<FinanceInstallment> buildFinanceSchedule({
  required double principalAmount,
  required double ratePerHundredPerMonth,
  required int tenureMonths,
  required FinanceRepaymentStyle style,
  required DateTime startDate,
}) {
  final monthlyInterest = roundFinanceMoney(
    principalAmount * (ratePerHundredPerMonth / 100),
  );

  if (style == FinanceRepaymentStyle.fullSettlementAtEnd) {
    return [
      FinanceInstallment(
        number: 1,
        dueDate: financeAddMonths(startDate, tenureMonths),
        interestDue: roundFinanceMoney(monthlyInterest * tenureMonths),
        principalDue: principalAmount,
      ),
    ];
  }

  return List.generate(tenureMonths, (index) {
    final isLast = index == tenureMonths - 1;
    return FinanceInstallment(
      number: index + 1,
      dueDate: financeAddMonths(startDate, index + 1),
      interestDue: monthlyInterest,
      principalDue: isLast ? principalAmount : 0,
    );
  });
}

List<FinanceInstallment> rebuildFinanceSchedulePreservingPayments({
  required List<FinanceInstallment> fresh,
  required List<FinanceInstallment> existing,
}) {
  return fresh.map((entry) {
    FinanceInstallment? old;
    for (final item in existing) {
      if (item.number == entry.number) {
        old = item;
        break;
      }
    }
    return entry.copyWith(
      paidAmount: old?.paidAmount ?? entry.paidAmount,
      paidDate: old?.paidDate,
      note: old?.note,
    );
  }).toList();
}

/// Principal still outstanding on a fixed installment schedule, after treating
/// each payment as interest first (same rule as reducing-balance).
double outstandingFinancePrincipal({
  required double originalPrincipal,
  required List<FinanceInstallment> schedule,
}) {
  var paidToPrincipal = 0.0;
  for (final entry in schedule) {
    final leftover = entry.paidAmount - entry.interestDue;
    if (leftover <= 0) continue;
    paidToPrincipal += leftover < entry.principalDue
        ? leftover
        : entry.principalDue;
  }
  final left = originalPrincipal - paidToPrincipal;
  return left < 0 ? 0 : roundFinanceMoney(left);
}

/// Extra interest after the last scheduled due date.
///
/// A 6-month loan whose last due was 12 days ago still earns those 12 days
/// on whatever principal is left. Months that already have an installment
/// are not counted twice.
double financePostScheduleInterest({
  required double originalPrincipal,
  required double ratePerHundredPerMonth,
  required List<FinanceInstallment> schedule,
  DateTime? asOf,
}) {
  if (schedule.isEmpty ||
      originalPrincipal <= 0 ||
      ratePerHundredPerMonth <= 0) {
    return 0;
  }
  var lastDue = schedule.first.dueDate;
  for (final entry in schedule) {
    if (entry.dueDate.isAfter(lastDue)) lastDue = entry.dueDate;
  }
  final days = financeAccrualDays(lastDue, asOf ?? DateTime.now());
  if (days <= 0) return 0;
  return financeAccruedInterest(
    outstandingPrincipal: outstandingFinancePrincipal(
      originalPrincipal: originalPrincipal,
      schedule: schedule,
    ),
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    days: days,
  );
}

int financeDaysPastScheduleEnd({
  required List<FinanceInstallment> schedule,
  DateTime? asOf,
}) {
  if (schedule.isEmpty) return 0;
  var lastDue = schedule.first.dueDate;
  for (final entry in schedule) {
    if (entry.dueDate.isAfter(lastDue)) lastDue = entry.dueDate;
  }
  return financeAccrualDays(lastDue, asOf ?? DateTime.now());
}

/// How local ₹ interest is counted: full months on the start-date anniversary,
/// then leftover calendar days at 1/30 of a month.
///
/// 3 March → 16 September is 6 months + 13 days (not 197 ÷ 30). That is the
/// same rule Split & Lend uses for a 6-month schedule plus extra days after
/// the last due date.
class LocalRupeePeriod {
  const LocalRupeePeriod({
    required this.months,
    required this.leftoverDays,
    required this.calendarDays,
  });

  final int months;
  final int leftoverDays;
  final int calendarDays;

  bool get isEmpty => months <= 0 && leftoverDays <= 0;

  String get chargedLabel {
    final parts = <String>[];
    if (months > 0) parts.add(months == 1 ? '1 month' : '$months months');
    if (leftoverDays > 0) {
      parts.add(leftoverDays == 1 ? '1 day' : '$leftoverDays days');
    }
    if (parts.isEmpty) return '0 days';
    return parts.join(' + ');
  }
}

LocalRupeePeriod localRupeePeriod(DateTime from, DateTime to) {
  final start = financeDateOnly(from);
  final end = financeDateOnly(to);
  final calendarDays = financeAccrualDays(start, end);
  if (calendarDays <= 0) {
    return const LocalRupeePeriod(months: 0, leftoverDays: 0, calendarDays: 0);
  }

  var months = 0;
  var cursor = start;
  while (true) {
    final next = financeAddMonths(cursor, 1);
    if (next.isAfter(end)) break;
    months += 1;
    cursor = next;
    if (months > 1200) break;
  }

  return LocalRupeePeriod(
    months: months,
    leftoverDays: financeAccrualDays(cursor, end),
    calendarDays: calendarDays,
  );
}

/// Monthly interest × complete month-anniversaries, plus leftover days at
/// [financeAccruedInterest]. Matches Split & Lend scheduled interest.
double localRupeeSimpleInterest({
  required double principal,
  required double ratePerHundredPerMonth,
  required DateTime from,
  required DateTime to,
}) {
  final period = localRupeePeriod(from, to);
  if (principal <= 0 || ratePerHundredPerMonth <= 0 || period.isEmpty) {
    return 0;
  }
  final monthly = roundFinanceMoney(principal * (ratePerHundredPerMonth / 100));
  final leftover = financeAccruedInterest(
    outstandingPrincipal: principal,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    days: period.leftoverDays,
  );
  return roundFinanceMoney(monthly * period.months + leftover);
}

DateTime financeAddMonths(DateTime date, int months) {
  final month = date.month - 1 + months;
  final year = date.year + month ~/ 12;
  final monthIndex = month % 12;
  final day = date.day;
  final lastDay = DateTime(year, monthIndex + 2, 0).day;
  return DateTime(year, monthIndex + 1, day > lastDay ? lastDay : day);
}
