import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

Transaction _txn(DateTime date) {
  return Transaction(
    uuid: date.toIso8601String(),
    title: 'Tea',
    amount: 10,
    type: TransactionType.expense,
    categoryId: 'food',
    date: date,
  );
}

void main() {
  test('record months keep one chip per month and always include today', () {
    final now = DateTime(2026, 9, 24);
    final months = recordMonthsFrom([
      _txn(DateTime(2026, 3, 2)),
      _txn(DateTime(2026, 3, 18)),
      _txn(DateTime(2025, 12, 1)),
    ], now: now);

    expect(months, [DateTime(2025, 12), DateTime(2026, 3), DateTime(2026, 9)]);
  });

  test('same calendar month ignores the day', () {
    expect(
      isSameCalendarMonth(DateTime(2026, 9, 1), DateTime(2026, 9, 30)),
      isTrue,
    );
    expect(
      isSameCalendarMonth(DateTime(2026, 8, 31), DateTime(2026, 9, 1)),
      isFalse,
    );
  });
}
