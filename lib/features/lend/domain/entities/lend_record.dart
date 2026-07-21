import 'package:mysphere/core/constants/app_constants.dart';

class LendRecord {
  const LendRecord({
    required this.uuid,
    required this.personName,
    required this.totalAmount,
    required this.paidAmount,
    required this.direction,
    required this.status,
    required this.date,
    this.kind = LendRecordKind.cash,
    this.itemName,
    this.monthlyEmiAmount,
    this.totalInstallments,
    this.paidInstallments = 0,
    this.note,
    this.id,
  });

  final int? id;
  final String uuid;
  final String personName;
  final double totalAmount;
  final double paidAmount;
  final LendDirection direction;
  final LendStatus status;
  final LendRecordKind kind;
  final String? itemName;
  final double? monthlyEmiAmount;
  final int? totalInstallments;
  final int paidInstallments;
  final DateTime date;
  final String? note;

  double get remaining => totalAmount - paidAmount;
  double get progress => totalAmount > 0 ? paidAmount / totalAmount : 0;

  bool get isLent => direction == LendDirection.lent;
  bool get isEmi => kind == LendRecordKind.emi;
  bool get isCardPurchase => kind == LendRecordKind.cardPurchase;

  String? get emiProgressLabel {
    if (totalInstallments == null || totalInstallments == 0) return null;
    return '$paidInstallments / $totalInstallments EMIs';
  }

  LendRecord copyWith({
    double? paidAmount,
    LendStatus? status,
    int? paidInstallments,
    String? note,
  }) {
    return LendRecord(
      id: id,
      uuid: uuid,
      personName: personName,
      totalAmount: totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      direction: direction,
      status: status ?? this.status,
      kind: kind,
      itemName: itemName,
      monthlyEmiAmount: monthlyEmiAmount,
      totalInstallments: totalInstallments,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      date: date,
      note: note ?? this.note,
    );
  }
}
