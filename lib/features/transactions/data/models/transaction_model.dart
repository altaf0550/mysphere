import 'package:mysphere/core/constants/app_constants.dart';

Map<String, dynamic> transactionToMap({
  required String uuid,
  required String title,
  required double amount,
  required TransactionType type,
  required String categoryId,
  required DateTime date,
  String? note,
  PaymentMethod paymentMethod = PaymentMethod.cash,
  String? creditCardId,
  String? lendRecordId,
  String? investmentId,
  SpendFrom spendFrom = SpendFrom.salary,
  String? savingsHoldingId,
  String? recurringTemplateId,
}) {
  return {
    'uuid': uuid,
    'title': title,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId,
    'date': date.toIso8601String(),
    if (note != null) 'note': note,
    'paymentMethod': paymentMethod.name,
    if (creditCardId != null) 'creditCardId': creditCardId,
    if (lendRecordId != null) 'lendRecordId': lendRecordId,
    if (investmentId != null) 'investmentId': investmentId,
    'spendFrom': spendFrom.name,
    if (savingsHoldingId != null) 'savingsHoldingId': savingsHoldingId,
    if (recurringTemplateId != null) 'recurringTemplateId': recurringTemplateId,
  };
}

TransactionType parseTransactionType(String value) =>
    TransactionType.values.byName(value);

PaymentMethod parsePaymentMethod(String value) =>
    PaymentMethod.values.byName(value);

SpendFrom parseSpendFrom(String? value) {
  if (value == null || value.isEmpty) return SpendFrom.salary;
  try {
    return SpendFrom.values.byName(value);
  } catch (_) {
    return SpendFrom.salary;
  }
}
