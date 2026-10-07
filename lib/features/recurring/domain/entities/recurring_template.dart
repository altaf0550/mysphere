import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

/// A monthly income or expense that reappears each fresh month for preview.
///
/// Templates live separately from actual [Transaction] records. Approving a
/// pending month occurrence creates a real transaction linked via
/// [Transaction.recurringTemplateId].
class RecurringTemplate {
  const RecurringTemplate({
    required this.uuid,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.dayOfMonth,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.paymentMethod = PaymentMethod.cash,
    this.creditCardId,
    this.spendFrom = SpendFrom.salary,
    this.savingsHoldingId,
  });

  final String uuid;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;

  /// Preferred calendar day (1–28). Clamped to the month’s last day on apply.
  final int dayOfMonth;

  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? note;
  final PaymentMethod paymentMethod;
  final String? creditCardId;
  final SpendFrom spendFrom;
  final String? savingsHoldingId;

  bool get isIncome => type == TransactionType.income;

  CategoryItem? get category => AppCategories.findById(categoryId);

  DateTime dateForMonth(DateTime month) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final day = dayOfMonth.clamp(1, lastDay);
    return DateTime(month.year, month.month, day);
  }

  RecurringTemplate copyWith({
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    int? dayOfMonth,
    bool? active,
    DateTime? updatedAt,
    String? note,
    PaymentMethod? paymentMethod,
    String? creditCardId,
    SpendFrom? spendFrom,
    String? savingsHoldingId,
    bool clearNote = false,
    bool clearCreditCardId = false,
    bool clearSavingsHoldingId = false,
  }) {
    return RecurringTemplate(
      uuid: uuid,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      active: active ?? this.active,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      note: clearNote ? null : (note ?? this.note),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      creditCardId: clearCreditCardId
          ? null
          : (creditCardId ?? this.creditCardId),
      spendFrom: spendFrom ?? this.spendFrom,
      savingsHoldingId: clearSavingsHoldingId
          ? null
          : (savingsHoldingId ?? this.savingsHoldingId),
    );
  }

  Map<String, dynamic> toMap() => {
    'uuid': uuid,
    'title': title,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId,
    'dayOfMonth': dayOfMonth,
    'active': active,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (note != null) 'note': note,
    'paymentMethod': paymentMethod.name,
    if (creditCardId != null) 'creditCardId': creditCardId,
    'spendFrom': spendFrom.name,
    if (savingsHoldingId != null) 'savingsHoldingId': savingsHoldingId,
  };

  factory RecurringTemplate.fromMap(Map<String, dynamic> map) {
    final day = (map['dayOfMonth'] as num?)?.toInt() ?? 1;
    return RecurringTemplate(
      uuid: map['uuid'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: TransactionType.values.byName(map['type'] as String),
      categoryId: map['categoryId'] as String,
      dayOfMonth: day.clamp(1, 28),
      active: map['active'] as bool? ?? true,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      note: map['note'] as String?,
      paymentMethod: PaymentMethod.values.byName(
        map['paymentMethod'] as String? ?? PaymentMethod.cash.name,
      ),
      creditCardId: map['creditCardId'] as String?,
      spendFrom: SpendFrom.values.byName(
        map['spendFrom'] as String? ?? SpendFrom.salary.name,
      ),
      savingsHoldingId: map['savingsHoldingId'] as String?,
    );
  }
}

enum RecurringOccurrenceStatus { pending, approved, skipped }

/// Per-month decision for one template (skip tracking; approved links a txn).
class RecurringOccurrence {
  const RecurringOccurrence({
    required this.templateId,
    required this.monthKey,
    required this.status,
    this.transactionUuid,
    this.updatedAt,
  });

  final String templateId;
  final String monthKey;
  final RecurringOccurrenceStatus status;
  final String? transactionUuid;
  final DateTime? updatedAt;

  String get docId => recurringOccurrenceDocId(monthKey, templateId);

  Map<String, dynamic> toMap() => {
    'templateId': templateId,
    'monthKey': monthKey,
    'status': status.name,
    if (transactionUuid != null) 'transactionUuid': transactionUuid,
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };

  factory RecurringOccurrence.fromMap(Map<String, dynamic> map) {
    return RecurringOccurrence(
      templateId: map['templateId'] as String,
      monthKey: map['monthKey'] as String,
      status: RecurringOccurrenceStatus.values.byName(
        map['status'] as String? ?? RecurringOccurrenceStatus.pending.name,
      ),
      transactionUuid: map['transactionUuid'] as String?,
      updatedAt: map['updatedAt'] is String
          ? DateTime.tryParse(map['updatedAt'] as String)
          : null,
    );
  }
}

String recurringOccurrenceDocId(String monthKey, String templateId) =>
    '${monthKey}_$templateId';

/// Active templates that still need a decision for [month].
List<RecurringTemplate> pendingTemplatesForMonth({
  required List<RecurringTemplate> templates,
  required List<Transaction> transactions,
  required List<RecurringOccurrence> occurrences,
  required DateTime month,
}) {
  final monthKey = budgetMonthKey(month);
  final decided = <String>{};
  for (final o in occurrences) {
    if (o.monthKey != monthKey) continue;
    if (o.status == RecurringOccurrenceStatus.skipped ||
        o.status == RecurringOccurrenceStatus.approved) {
      decided.add(o.templateId);
    }
  }
  for (final t in transactions) {
    final templateId = t.recurringTemplateId;
    if (templateId == null || templateId.isEmpty) continue;
    if (t.date.year == month.year && t.date.month == month.month) {
      decided.add(templateId);
    }
  }

  final pending = templates
      .where((t) => t.active && !decided.contains(t.uuid))
      .toList();
  pending.sort((a, b) {
    final dayCmp = a.dayOfMonth.compareTo(b.dayOfMonth);
    if (dayCmp != 0) return dayCmp;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return pending;
}
