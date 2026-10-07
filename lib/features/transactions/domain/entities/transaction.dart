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
    this.creditCardId,
    this.lendRecordId,
    this.investmentId,
    this.spendFrom = SpendFrom.salary,
    this.savingsHoldingId,
    this.recurringTemplateId,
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

  /// When [paymentMethod] is card — which card was charged.
  final String? creditCardId;

  /// Optional link back to an EMI / lend repayment.
  final String? lendRecordId;

  /// Optional link to a portfolio SIP / investment cash outflow.
  final String? investmentId;

  /// Salary (default), a savings pot, or pass-through money.
  final SpendFrom spendFrom;

  /// Which savings holding funded this spend. Set when [spendFrom] is savings.
  final String? savingsHoldingId;

  /// When this record was created from a monthly template for the month.
  final String? recurringTemplateId;

  bool get isIncome => type == TransactionType.income;

  /// Card charges raise outstanding; salary envelopes only for cash/UPI/bank.
  /// Savings and pass-through spends do not touch this month’s salary.
  bool get hitsSalaryBudget =>
      type == TransactionType.expense &&
      paymentMethod != PaymentMethod.card &&
      spendFrom == SpendFrom.salary;

  CategoryItem? get category => AppCategories.findById(categoryId);

  Transaction copyWith({
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    DateTime? date,
    String? note,
    PaymentMethod? paymentMethod,
    String? creditCardId,
    String? lendRecordId,
    String? investmentId,
    SpendFrom? spendFrom,
    String? savingsHoldingId,
    String? recurringTemplateId,
    bool clearNote = false,
    bool clearCreditCardId = false,
    bool clearLendRecordId = false,
    bool clearInvestmentId = false,
    bool clearSavingsHoldingId = false,
    bool clearRecurringTemplateId = false,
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
      creditCardId: clearCreditCardId
          ? null
          : (creditCardId ?? this.creditCardId),
      lendRecordId: clearLendRecordId
          ? null
          : (lendRecordId ?? this.lendRecordId),
      investmentId: clearInvestmentId
          ? null
          : (investmentId ?? this.investmentId),
      spendFrom: spendFrom ?? this.spendFrom,
      savingsHoldingId: clearSavingsHoldingId
          ? null
          : (savingsHoldingId ?? this.savingsHoldingId),
      recurringTemplateId: clearRecurringTemplateId
          ? null
          : (recurringTemplateId ?? this.recurringTemplateId),
    );
  }
}
