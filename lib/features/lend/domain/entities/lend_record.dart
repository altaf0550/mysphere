import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';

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
    this.financePayments = const [],
    this.note,
    this.dueDate,
    this.contactPhone,
    this.creditCardId,
    this.linkedBorrowedRecordId,
    this.purposeGroup,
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

  /// Optional label that groups related borrows (e.g. "House") for future AI planning.
  final String? purposeGroup;
  final double? monthlyEmiAmount;
  final int? totalInstallments;
  final int paidInstallments;
  final List<EmiInstallment> installments;
  final double? principalAmount;
  final double? interestRatePerHundred;
  final int? financeTenureMonths;
  final FinanceRepaymentStyle? financeRepaymentStyle;
  final List<FinanceInstallment> financeInstallments;
  final List<FinancePayment> financePayments;
  final DateTime date;
  final String? note;
  final DateTime? dueDate;

  /// Digits only; used to open a WhatsApp chat for reminders.
  final String? contactPhone;

  /// Card this EMI or borrowed card purchase is tied to.
  ///
  /// A lent EMI keeps the card the other person is covering. That link does
  /// not post a second purchase.
  final String? creditCardId;

  /// For lent EMI: borrowed vendor EMI that pass-through payments settle.
  final String? linkedBorrowedRecordId;

  DateTime get startDate => date;

  /// User-facing description; stored in [note].
  String? get description {
    final value = note?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  bool get isLent => direction == LendDirection.lent;

  /// Lent money still outstanding — you can send a WhatsApp reminder.
  bool get canRemind => isLent && status != LendStatus.settled && remaining > 0;

  bool get isEmi => kind == LendRecordKind.emi;
  bool get isCardPurchase => kind == LendRecordKind.cardPurchase;
  bool get isFinance => kind == LendRecordKind.finance;
  bool get hasEmiSchedule => isEmi && installments.isNotEmpty;
  bool get hasFinanceSchedule => isFinance && financeInstallments.isNotEmpty;
  bool get usesReducingBalance =>
      isFinance &&
      financeRepaymentStyle == FinanceRepaymentStyle.reducingBalance;
  bool get hasFinanceTracking => hasFinanceSchedule || usesReducingBalance;
  bool get isOpenEndedFinance =>
      usesReducingBalance &&
      (financeTenureMonths == null || financeTenureMonths! <= 0);

  FinanceLedgerSnapshot? get financeLedger {
    if (!usesReducingBalance) return null;
    final principal = principalAmount;
    final rate = interestRatePerHundred;
    if (principal == null || principal <= 0 || rate == null || rate <= 0) {
      return null;
    }
    return snapshotFinanceLedger(
      originalPrincipal: principal,
      ratePerHundredPerMonth: rate,
      startDate: date,
      payments: financePayments,
    );
  }

  double get remaining {
    final ledger = financeLedger;
    if (ledger != null) return ledger.amountDue;
    if (hasFinanceSchedule) {
      return roundFinanceMoney(
        totalAmount - paidAmount + financeRunningExtraInterest,
      );
    }
    return totalAmount - paidAmount;
  }

  /// Days of interest after the last scheduled due, when the loan is still open.
  double get financeRunningExtraInterest {
    if (!hasFinanceSchedule) return 0;
    final principal = principalAmount;
    final rate = interestRatePerHundred;
    if (principal == null || principal <= 0 || rate == null || rate <= 0) {
      return 0;
    }
    return financePostScheduleInterest(
      originalPrincipal: principal,
      ratePerHundredPerMonth: rate,
      schedule: financeInstallments,
    );
  }

  double get progress {
    final ledger = financeLedger;
    if (ledger != null) {
      if (ledger.originalPrincipal <= 0) return 0;
      if (ledger.isSettled) return 1;
      return (ledger.principalCollected / ledger.originalPrincipal).clamp(
        0.0,
        1.0,
      );
    }
    return totalAmount > 0 ? paidAmount / totalAmount : 0;
  }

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

  bool get hasLinkedCard {
    final id = creditCardId;
    return id != null && id.isNotEmpty;
  }

  bool get isScheduleOverdue {
    if (status == LendStatus.settled) return false;
    if (hasEmiSchedule) {
      final next = nextDueInstallment;
      return next != null && next.status == EmiInstallmentStatus.overdue;
    }
    if (usesReducingBalance) {
      if (dueDate != null && _isDueDatePast) return true;
      final next = financeLedger?.nextInterestDueDate;
      if (next == null) return false;
      final today = DateTime.now();
      final dueDay = DateTime(next.year, next.month, next.day);
      final now = DateTime(today.year, today.month, today.day);
      return now.isAfter(dueDay);
    }
    if (hasFinanceSchedule) {
      final next = nextDueFinanceInstallment;
      return next != null && next.status == FinanceInstallmentStatus.overdue;
    }
    return _isDueDatePast;
  }

  bool get isDueThisMonth {
    if (status == LendStatus.settled) return false;
    final now = DateTime.now();
    bool inThisMonth(DateTime due) =>
        due.year == now.year && due.month == now.month;
    if (nextDueInstallment != null &&
        inThisMonth(nextDueInstallment!.dueDate)) {
      return true;
    }
    if (nextDueFinanceInstallment != null &&
        inThisMonth(nextDueFinanceInstallment!.dueDate)) {
      return true;
    }
    final nextInterest = financeLedger?.nextInterestDueDate;
    if (nextInterest != null && inThisMonth(nextInterest)) return true;
    if (dueDate != null && inThisMonth(dueDate!)) return true;
    return false;
  }

  bool get _isDueDatePast {
    final due = dueDate;
    if (due == null) return false;
    final now = DateTime.now();
    final dueDay = DateTime(due.year, due.month, due.day);
    final today = DateTime(now.year, now.month, now.day);
    return dueDay.isBefore(today);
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
    List<FinancePayment>? financePayments,
    DateTime? date,
    String? note,
    DateTime? dueDate,
    String? contactPhone,
    String? creditCardId,
    String? linkedBorrowedRecordId,
    String? purposeGroup,
    bool clearItemName = false,
    bool clearNote = false,
    bool clearDueDate = false,
    bool clearMonthlyEmi = false,
    bool clearTotalInstallments = false,
    bool clearFinance = false,
    bool clearFinanceTenureMonths = false,
    bool clearContactPhone = false,
    bool clearCreditCardId = false,
    bool clearLinkedBorrowedRecordId = false,
    bool clearPurposeGroup = false,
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
      purposeGroup: clearPurposeGroup
          ? null
          : (purposeGroup ?? this.purposeGroup),
      monthlyEmiAmount: clearMonthlyEmi
          ? null
          : (monthlyEmiAmount ?? this.monthlyEmiAmount),
      totalInstallments: clearTotalInstallments
          ? null
          : (totalInstallments ?? this.totalInstallments),
      paidInstallments: paidInstallments ?? this.paidInstallments,
      installments: installments ?? this.installments,
      principalAmount: clearFinance
          ? null
          : (principalAmount ?? this.principalAmount),
      interestRatePerHundred: clearFinance
          ? null
          : (interestRatePerHundred ?? this.interestRatePerHundred),
      financeTenureMonths: clearFinance || clearFinanceTenureMonths
          ? null
          : (financeTenureMonths ?? this.financeTenureMonths),
      financeRepaymentStyle: clearFinance
          ? null
          : (financeRepaymentStyle ?? this.financeRepaymentStyle),
      financeInstallments: clearFinance
          ? const []
          : (financeInstallments ?? this.financeInstallments),
      financePayments: clearFinance
          ? const []
          : (financePayments ?? this.financePayments),
      date: date ?? this.date,
      note: clearNote ? null : (note ?? this.note),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      contactPhone: clearContactPhone
          ? null
          : (contactPhone ?? this.contactPhone),
      creditCardId: clearCreditCardId
          ? null
          : (creditCardId ?? this.creditCardId),
      linkedBorrowedRecordId: clearLinkedBorrowedRecordId
          ? null
          : (linkedBorrowedRecordId ?? this.linkedBorrowedRecordId),
    );
  }

  static LendRecord withSyncedEmiTotals(LendRecord record) {
    if (!record.hasEmiSchedule) return record;
    final paid = record.installments.fold(0.0, (sum, e) => sum + e.paidAmount);
    final paidCount = record.installments.where((e) => e.isPaid).length;
    return record.copyWith(
      paidAmount: paid,
      paidInstallments: paidCount,
      status: _statusFor(paid, record.totalAmount),
    );
  }

  static LendRecord withSyncedFinanceTotals(LendRecord record) {
    if (record.usesReducingBalance) {
      final principal = record.principalAmount;
      final rate = record.interestRatePerHundred;
      if (principal == null || principal <= 0 || rate == null || rate <= 0) {
        return record;
      }
      final ledger = snapshotFinanceLedger(
        originalPrincipal: principal,
        ratePerHundredPerMonth: rate,
        startDate: record.date,
        payments: record.financePayments,
      );
      return record.copyWith(
        financePayments: ledger.payments,
        paidAmount: ledger.totalPaid,
        status: ledger.isSettled
            ? LendStatus.settled
            : ledger.totalPaid > 0
            ? LendStatus.partial
            : LendStatus.pending,
      );
    }
    if (!record.hasFinanceSchedule) return record;
    final paid = record.financeInstallments.fold(
      0.0,
      (sum, e) => sum + e.paidAmount,
    );
    final due = record.totalAmount + record.financeRunningExtraInterest;
    return record.copyWith(paidAmount: paid, status: _statusFor(paid, due));
  }

  static LendStatus _statusFor(double paid, double total) {
    if (paid >= total) return LendStatus.settled;
    if (paid > 0) return LendStatus.partial;
    return LendStatus.pending;
  }
}
