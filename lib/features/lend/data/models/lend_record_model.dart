import 'package:mysphere/core/constants/app_constants.dart';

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
  String? note,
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
    'date': date.toIso8601String(),
    'note': note,
    'createdAt': DateTime.now().toIso8601String(),
  };
}

LendDirection parseLendDirection(String value) =>
    LendDirection.values.byName(value);

LendStatus parseLendStatus(String value) => LendStatus.values.byName(value);

LendRecordKind parseLendRecordKind(String? value) {
  if (value == null) return LendRecordKind.cash;
  return LendRecordKind.values.byName(value);
}
