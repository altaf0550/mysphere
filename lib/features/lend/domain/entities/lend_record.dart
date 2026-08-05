import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';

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
    this.installments = const [],
    this.principalAmount,
    this.interestRatePerHundred,
    this.financeTenureMonths,
    this.financeRepaymentStyle,
    this.financeInstallments = const [],
    this.note,
    this.creditCardId,
    this.linkedBorrowedRecordId,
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
  final List<EmiInstallment> installments;
  final double? principalAmount;
  final double? interestRatePerHundred;
  final int? financeTenureMonths;
  final FinanceRepaymentStyle? financeRepaymentStyle;
  final List<FinanceInstallment> financeInstallments;
  final DateTime date;
  final String? note;

  /// When EMI / card purchase was charged on a tracked credit card.
  final String? creditCardId;

  /// For lent EMI: borrowed vendor EMI that pass-through payments settle.
  final String? linkedBorrowedRecordId;

  DateTime get startDate => date;

  double get remaining => totalAmount - paidAmount;
  double get progress => totalAmount > 0 ? paidAmount / totalAmount : 0;

  bool get isLent => direction == LendDirection.lent;
  bool get isEmi => kind == LendRecordKind.emi;
  bool get isCardPurchase => kind == LendRecordKind.cardPurchase;
  bool get isFinance => kind == LendRecordKind.finance;
  bool get hasEmiSchedule => isEmi && installments.isNotEmpty;
  bool get hasFinanceSchedule => isFinance && financeInstallments.isNotEmpty;

  int get computedPaidInstallments =>
      installments.where((e) => e.isPaid).length;

  String? get emiProgressLabel {
    if (totalInstallments == null || totalInstallments == 0) return null;
    final paid = hasEmiSchedule ? computedPaidInstallments : paidInstallments;
    return '$paid / $totalInstallments EMIs';
  }

  EmiInstallment? get nextDueInstallment {
    if (!hasEmiSchedule) return null;
    final unpaid = installments.where((e) => !e.isPaid).toList();
    if (unpaid.isEmpty) return null;
    unpaid.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return unpaid.first;
  }

  FinanceInstallment? get nextDueFinanceInstallment {
    if (!hasFinanceSchedule) return null;
    final unpaid = financeInstallments.where((e) => !e.isPaid).toList();
    if (unpaid.isEmpty) return null;
    unpaid.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return unpaid.first;
  }

  LendRecord copyWith({
    String? personName,
    double? totalAmount,
    double? paidAmount,
    LendDirection? direction,
    LendStatus? status,
    LendRecordKind? kind,
    String? itemName,
    double? monthlyEmiAmount,
    int? totalInstallments,
    int? paidInstallments,
    List<EmiInstallment>? installments,
    double? principalAmount,
    double? interestRatePerHundred,
    int? financeTenureMonths,
    FinanceRepaymentStyle? financeRepaymentStyle,
    List<FinanceInstallment>? financeInstallments,
    DateTime? date,
    String? note,
    String? creditCardId,
    String? linkedBorrowedRecordId,
    bool clearItemName = false,
    bool clearNote = false,
    bool clearMonthlyEmi = false,
    bool clearTotalInstallments = false,
    bool clearFinance = false,
    bool clearCreditCardId = false,
    bool clearLinkedBorrowedRecordId = false,
  }) {
    return LendRecord(
      id: id,
      uuid: uuid,
      personName: personName ?? this.personName,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      direction: direction ?? this.direction,
      status: status ?? this.status,
      kind: kind ?? this.kind,
      itemName: clearItemName ? null : (itemName ?? this.itemName),
      monthlyEmiAmount:
          clearMonthlyEmi ? null : (monthlyEmiAmount ?? this.monthlyEmiAmount),
      totalInstallments: clearTotalInstallments
          ? null
          : (totalInstallments ?? this.totalInstallments),
      paidInstallments: paidInstallments ?? this.paidInstallments,
      installments: installments ?? this.installments,
      principalAmount: clearFinance ? null : (principalAmount ?? this.principalAmount),
      interestRatePerHundred: clearFinance
          ? null
          : (interestRatePerHundred ?? this.interestRatePerHundred),
      financeTenureMonths:
          clearFinance ? null : (financeTenureMonths ?? this.financeTenureMonths),
      financeRepaymentStyle: clearFinance
          ? null
          : (financeRepaymentStyle ?? this.financeRepaymentStyle),
      financeInstallments:
          clearFinance ? const [] : (financeInstallments ?? this.financeInstallments),
      date: date ?? this.date,
      note: clearNote ? null : (note ?? this.note),
      creditCardId:
          clearCreditCardId ? null : (creditCardId ?? this.creditCardId),
      linkedBorrowedRecordId: clearLinkedBorrowedRecordId
          ? null
          : (linkedBorrowedRecordId ?? this.linkedBorrowedRecordId),
    );
  }

  static LendRecord withSyncedEmiTotals(LendRecord record) {
    if (!record.hasEmiSchedule) return record;
    final paid =
        record.installments.fold(0.0, (sum, e) => sum + e.paidAmount);
    final paidCount = record.installments.where((e) => e.isPaid).length;
    return record.copyWith(
      paidAmount: paid,
      paidInstallments: paidCount,
      status: _statusFor(paid, record.totalAmount),
    );
  }

  static LendRecord withSyncedFinanceTotals(LendRecord record) {
    if (!record.hasFinanceSchedule) return record;
    final paid = record.financeInstallments.fold(0.0, (sum, e) => sum + e.paidAmount);
    return record.copyWith(
      paidAmount: paid,
      status: _statusFor(paid, record.totalAmount),
    );
  }

  static LendStatus _statusFor(double paid, double total) {
    if (paid >= total) return LendStatus.settled;
    if (paid > 0) return LendStatus.partial;
    return LendStatus.pending;
  }
}
