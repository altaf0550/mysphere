import 'package:mysphere/core/constants/app_constants.dart';

class Transaction {
  const Transaction({
    required this.uuid,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note,
    this.paymentMethod = PaymentMethod.cash,
    this.id,
  });

  final int? id;
  final String uuid;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final DateTime date;
  final String? note;
  final PaymentMethod paymentMethod;

  bool get isIncome => type == TransactionType.income;

  CategoryItem? get category => AppCategories.findById(categoryId);

  Transaction copyWith({
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    DateTime? date,
    String? note,
    PaymentMethod? paymentMethod,
    bool clearNote = false,
  }) {
    return Transaction(
      id: id,
      uuid: uuid,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: clearNote ? null : (note ?? this.note),
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }
}
