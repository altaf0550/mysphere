import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';

Map<String, dynamic> lendRecordToMap({
  required String uuid,
  required String personName,
  required double totalAmount,
  required double paidAmount,
  required LendDirection direction,
  required LendStatus status,
  required DateTime date,
  LendRecordKind kind = LendRecordKind.cash,
  String? itemName,
  double? monthlyEmiAmount,
  int? totalInstallments,
  int paidInstallments = 0,
  List<EmiInstallment> installments = const [],
  double? principalAmount,
  double? interestRatePerHundred,
  int? financeTenureMonths,
  FinanceRepaymentStyle? financeRepaymentStyle,
  List<FinanceInstallment> financeInstallments = const [],
  List<FinancePayment> financePayments = const [],
  String? note,
  DateTime? dueDate,
  String? contactPhone,
  String? creditCardId,
  String? linkedBorrowedRecordId,
  String? purposeGroup,
}) {
  return {
    'uuid': uuid,
    'personName': personName,
    'totalAmount': totalAmount,
    'paidAmount': paidAmount,
    'direction': direction.name,
    'status': status.name,
    'kind': kind.name,
    'itemName': itemName,
    'monthlyEmiAmount': monthlyEmiAmount,
    'totalInstallments': totalInstallments,
    'paidInstallments': paidInstallments,
    'installments': installments.map((e) => e.toMap()).toList(),
    'principalAmount': principalAmount,
    'interestRatePerHundred': interestRatePerHundred,
    'financeTenureMonths': financeTenureMonths,
    'financeRepaymentStyle': financeRepaymentStyle?.name,
    'financeInstallments': financeInstallments.map((e) => e.toMap()).toList(),
    'financePayments': financePayments.map((e) => e.toMap()).toList(),
    'date': date.toIso8601String(),
    if (note != null) 'note': note,
    if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
    if (contactPhone != null) 'contactPhone': contactPhone,
    if (creditCardId != null) 'creditCardId': creditCardId,
    if (linkedBorrowedRecordId != null)
      'linkedBorrowedRecordId': linkedBorrowedRecordId,
    if (purposeGroup != null && purposeGroup.trim().isNotEmpty)
      'purposeGroup': purposeGroup.trim(),
  };
}

LendDirection parseLendDirection(String value) =>
    LendDirection.values.byName(value);

LendStatus parseLendStatus(String value) => LendStatus.values.byName(value);

LendRecordKind parseLendRecordKind(String? value) {
  if (value == null) return LendRecordKind.cash;
  return LendRecordKind.values.byName(value);
}

List<EmiInstallment> parseInstallments(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .map((e) => EmiInstallment.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();
}

FinanceRepaymentStyle? parseFinanceRepaymentStyle(String? value) {
  if (value == null || value.isEmpty) return null;
  for (final style in FinanceRepaymentStyle.values) {
    if (style.name == value) return style;
  }
  return null;
}

List<FinanceInstallment> parseFinanceInstallments(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .map(
        (e) => FinanceInstallment.fromMap(Map<String, dynamic>.from(e as Map)),
      )
      .toList();
}

List<FinancePayment> parseFinancePayments(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .map((e) => FinancePayment.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();
}
