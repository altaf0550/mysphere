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
}) {
  return {
    'uuid': uuid,
    'title': title,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId,
    'date': date.toIso8601String(),
    'note': note,
    'paymentMethod': paymentMethod.name,
    if (creditCardId != null) 'creditCardId': creditCardId,
    if (lendRecordId != null) 'lendRecordId': lendRecordId,
    'createdAt': DateTime.now().toIso8601String(),
  };
}

TransactionType parseTransactionType(String value) =>
    TransactionType.values.byName(value);

PaymentMethod parsePaymentMethod(String value) =>
    PaymentMethod.values.byName(value);
