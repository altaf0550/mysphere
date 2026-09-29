import 'package:mysphere/core/constants/app_constants.dart';

class EmiInstallment {
  const EmiInstallment({
    required this.number,
    required this.baseEmi,
    required this.dueDate,
    this.addonAmount = 0,
    this.paidAmount = 0,
    this.paidDate,
    this.note,
    this.isPassThrough = false,
    this.settledWithStatement = false,
  });

  final int number;
  final double baseEmi;
  final double addonAmount;
  final double paidAmount;
  final DateTime dueDate;
  final DateTime? paidDate;
  final String? note;

  /// Money moved through you to a vendor — does not change Available.
  final bool isPassThrough;

  /// Paid because the card statement was paid. Cash left once, via Pay bill.
  final bool settledWithStatement;

  double get needToPay => baseEmi + addonAmount;

  EmiInstallmentStatus get status {
    if (needToPay <= 0) return EmiInstallmentStatus.pending;
    if (paidAmount >= needToPay) return EmiInstallmentStatus.paid;
    if (paidAmount > 0) return EmiInstallmentStatus.partial;
    final today = DateTime.now();
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final now = DateTime(today.year, today.month, today.day);
    if (now.isAfter(due)) return EmiInstallmentStatus.overdue;
    return EmiInstallmentStatus.pending;
  }

  bool get isPaid => status == EmiInstallmentStatus.paid;

  double get balance => (needToPay - paidAmount).clamp(0, double.infinity);

  /// Amount that should hit salary / Available cashflow.
  ///
  /// Pass-through money is not the user's. A card EMI paid inside the
  /// statement is already in that bill, so it is not a second expense.
  double get cashflowAmount =>
      (isPassThrough || settledWithStatement) ? 0 : paidAmount;

  EmiInstallment copyWith({
    double? baseEmi,
    double? addonAmount,
    double? paidAmount,
    DateTime? dueDate,
    DateTime? paidDate,
    String? note,
    bool? isPassThrough,
    bool? settledWithStatement,
    bool clearPaidDate = false,
    bool clearNote = false,
  }) {
    return EmiInstallment(
      number: number,
      baseEmi: baseEmi ?? this.baseEmi,
      addonAmount: addonAmount ?? this.addonAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      dueDate: dueDate ?? this.dueDate,
      paidDate: clearPaidDate ? null : (paidDate ?? this.paidDate),
      note: clearNote ? null : (note ?? this.note),
      isPassThrough: isPassThrough ?? this.isPassThrough,
      settledWithStatement: settledWithStatement ?? this.settledWithStatement,
    );
  }

  Map<String, dynamic> toMap() => {
    'number': number,
    'baseEmi': baseEmi,
    'addonAmount': addonAmount,
    'paidAmount': paidAmount,
    'dueDate': dueDate.toIso8601String(),
    'paidDate': paidDate?.toIso8601String(),
    'note': note,
    'isPassThrough': isPassThrough,
    'settledWithStatement': settledWithStatement,
  };

  factory EmiInstallment.fromMap(Map<String, dynamic> map) {
    return EmiInstallment(
      number: map['number'] as int,
      baseEmi: (map['baseEmi'] as num).toDouble(),
      addonAmount: (map['addonAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0,
      dueDate: DateTime.parse(map['dueDate'] as String),
      paidDate: map['paidDate'] != null
          ? DateTime.parse(map['paidDate'] as String)
          : null,
      note: map['note'] as String?,
      isPassThrough: map['isPassThrough'] as bool? ?? false,
      settledWithStatement: map['settledWithStatement'] as bool? ?? false,
    );
  }
}

List<EmiInstallment> buildEmiSchedule({
  required DateTime startDate,
  required double monthlyEmi,
  required int count,
  List<double>? installmentAmounts,
}) {
  final amounts = installmentAmounts ?? List.filled(count, monthlyEmi);
  return List.generate(count, (index) {
    final dueDate = _addMonths(startDate, index + 1);
    final baseEmi = index < amounts.length ? amounts[index] : monthlyEmi;
    return EmiInstallment(
      number: index + 1,
      baseEmi: baseEmi,
      dueDate: dueDate,
    );
  });
}

/// Builds schedule from legacy aggregate paid amount (for migration).
List<EmiInstallment> buildEmiScheduleWithLegacyPaid({
  required DateTime startDate,
  required double monthlyEmi,
  required int count,
  required double legacyPaidAmount,
}) {
  final schedule = buildEmiSchedule(
    startDate: startDate,
    monthlyEmi: monthlyEmi,
    count: count,
  );
  if (legacyPaidAmount <= 0) return schedule;

  var remaining = legacyPaidAmount;
  return schedule.map((emi) {
    if (remaining <= 0) return emi;
    final pay = remaining >= emi.baseEmi ? emi.baseEmi : remaining;
    remaining -= pay;
    return emi.copyWith(
      paidAmount: pay,
      paidDate: pay >= emi.baseEmi ? dueDateOrNow(emi.dueDate) : null,
    );
  }).toList();
}

DateTime dueDateOrNow(DateTime due) {
  final now = DateTime.now();
  return due.isBefore(now) ? due : now;
}

List<EmiInstallment> rebuildEmiSchedulePreservingPayments({
  required DateTime startDate,
  required List<double> installmentAmounts,
  required List<EmiInstallment> existing,
}) {
  return List.generate(installmentAmounts.length, (index) {
    final number = index + 1;
    EmiInstallment? old;
    for (final emi in existing) {
      if (emi.number == number) {
        old = emi;
        break;
      }
    }
    final dueDate = _addMonths(startDate, index + 1);
    return EmiInstallment(
      number: number,
      baseEmi: installmentAmounts[index],
      dueDate: dueDate,
      addonAmount: old?.addonAmount ?? 0,
      paidAmount: old?.paidAmount ?? 0,
      paidDate: old?.paidDate,
      note: old?.note,
      isPassThrough: old?.isPassThrough ?? false,
      settledWithStatement: old?.settledWithStatement ?? false,
    );
  });
}

DateTime _addMonths(DateTime date, int months) {
  final month = date.month - 1 + months;
  final year = date.year + month ~/ 12;
  final monthIndex = month % 12;
  final day = date.day;
  final lastDay = DateTime(year, monthIndex + 2, 0).day;
  return DateTime(year, monthIndex + 1, day > lastDay ? lastDay : day);
}
