import 'package:mysphere/core/constants/app_constants.dart';

class FinanceInstallment {
  const FinanceInstallment({
    required this.number,
    required this.dueDate,
    required this.interestDue,
    this.principalDue = 0,
    this.paidAmount = 0,
    this.paidDate,
    this.note,
  });

  final int number;
  final DateTime dueDate;
  final double interestDue;
  final double principalDue;
  final double paidAmount;
  final DateTime? paidDate;
  final String? note;

  double get needToPay => interestDue + principalDue;

  FinanceInstallmentStatus get status {
    if (needToPay <= 0) return FinanceInstallmentStatus.pending;
    if (paidAmount >= needToPay) return FinanceInstallmentStatus.paid;
    if (paidAmount > 0) return FinanceInstallmentStatus.partial;
    final today = DateTime.now();
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final now = DateTime(today.year, today.month, today.day);
    if (now.isAfter(due)) return FinanceInstallmentStatus.overdue;
    return FinanceInstallmentStatus.pending;
  }

  bool get isPaid => status == FinanceInstallmentStatus.paid;

  FinanceInstallment copyWith({
    DateTime? dueDate,
    double? interestDue,
    double? principalDue,
    double? paidAmount,
    DateTime? paidDate,
    String? note,
    bool clearPaidDate = false,
    bool clearNote = false,
  }) {
    return FinanceInstallment(
      number: number,
      dueDate: dueDate ?? this.dueDate,
      interestDue: interestDue ?? this.interestDue,
      principalDue: principalDue ?? this.principalDue,
      paidAmount: paidAmount ?? this.paidAmount,
      paidDate: clearPaidDate ? null : (paidDate ?? this.paidDate),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toMap() => {
        'number': number,
        'dueDate': dueDate.toIso8601String(),
        'interestDue': interestDue,
        'principalDue': principalDue,
        'paidAmount': paidAmount,
        'paidDate': paidDate?.toIso8601String(),
        'note': note,
      };

  factory FinanceInstallment.fromMap(Map<String, dynamic> map) {
    return FinanceInstallment(
      number: map['number'] as int,
      dueDate: DateTime.parse(map['dueDate'] as String),
      interestDue: (map['interestDue'] as num).toDouble(),
      principalDue: (map['principalDue'] as num?)?.toDouble() ?? 0,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0,
      paidDate: map['paidDate'] != null
          ? DateTime.parse(map['paidDate'] as String)
          : null,
      note: map['note'] as String?,
    );
  }
}
