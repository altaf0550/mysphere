import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';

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
  final int tenureMonths;
  final FinanceRepaymentStyle style;
  final double monthlyInterestAmount;
  final double totalInterestAmount;
  final double totalRepayableAmount;
  final List<FinanceInstallment> schedule;
}

FinanceSetupResult? calculateFinanceSetup({
  required double principalAmount,
  required double ratePerHundredPerMonth,
  required int tenureMonths,
  required FinanceRepaymentStyle style,
  required DateTime startDate,
}) {
  if (principalAmount <= 0 || ratePerHundredPerMonth <= 0 || tenureMonths <= 0) {
    return null;
  }

  final monthlyInterest = double.parse(
    (principalAmount * (ratePerHundredPerMonth / 100)).toStringAsFixed(2),
  );
  final totalInterest = double.parse(
    (monthlyInterest * tenureMonths).toStringAsFixed(2),
  );
  final schedule = buildFinanceSchedule(
    principalAmount: principalAmount,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    tenureMonths: tenureMonths,
    style: style,
    startDate: startDate,
  );

  return FinanceSetupResult(
    principalAmount: principalAmount,
    ratePerHundredPerMonth: ratePerHundredPerMonth,
    tenureMonths: tenureMonths,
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
  final monthlyInterest = double.parse(
    (principalAmount * (ratePerHundredPerMonth / 100)).toStringAsFixed(2),
  );

  if (style == FinanceRepaymentStyle.fullSettlementAtEnd) {
    return [
      FinanceInstallment(
        number: 1,
        dueDate: _addMonths(startDate, tenureMonths),
        interestDue: double.parse(
          (monthlyInterest * tenureMonths).toStringAsFixed(2),
        ),
        principalDue: principalAmount,
      ),
    ];
  }

  return List.generate(tenureMonths, (index) {
    final isLast = index == tenureMonths - 1;
    return FinanceInstallment(
      number: index + 1,
      dueDate: _addMonths(startDate, index + 1),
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

DateTime _addMonths(DateTime date, int months) {
  final month = date.month - 1 + months;
  final year = date.year + month ~/ 12;
  final monthIndex = month % 12;
  final day = date.day;
  final lastDay = DateTime(year, monthIndex + 2, 0).day;
  return DateTime(year, monthIndex + 1, day > lastDay ? lastDay : day);
}
