import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

RecurringTemplate _template(String id, {bool active = true}) {
  final now = DateTime(2026, 1, 1);
  return RecurringTemplate(
    uuid: id,
    title: 'Rent',
    amount: 1000,
    type: TransactionType.expense,
    categoryId: AppCategories.expense.first.id,
    dayOfMonth: 5,
    active: active,
    createdAt: now,
    updatedAt: now,
  );
}

Transaction _txn(String templateId, DateTime date) {
  return Transaction(
    uuid: 'txn-$templateId-${date.month}',
    title: 'Rent',
    amount: 1000,
    type: TransactionType.expense,
    categoryId: AppCategories.expense.first.id,
    date: date,
    recurringTemplateId: templateId,
  );
}

void main() {
  test('pendingTemplatesForMonth lists active templates without decision', () {
    final month = DateTime(2026, 3);
    final pending = pendingTemplatesForMonth(
      templates: [_template('a'), _template('b', active: false)],
      transactions: const [],
      occurrences: const [],
      month: month,
    );
    expect(pending.map((t) => t.uuid), ['a']);
  });

  test('pendingTemplatesForMonth excludes approved txn in month', () {
    final month = DateTime(2026, 3);
    final pending = pendingTemplatesForMonth(
      templates: [_template('a')],
      transactions: [_txn('a', DateTime(2026, 3, 5))],
      occurrences: const [],
      month: month,
    );
    expect(pending, isEmpty);
  });

  test('pendingTemplatesForMonth excludes skipped occurrence', () {
    final month = DateTime(2026, 3);
    final pending = pendingTemplatesForMonth(
      templates: [_template('a')],
      transactions: const [],
      occurrences: const [
        RecurringOccurrence(
          templateId: 'a',
          monthKey: '2026-03',
          status: RecurringOccurrenceStatus.skipped,
        ),
      ],
      month: month,
    );
    expect(pending, isEmpty);
  });
}
