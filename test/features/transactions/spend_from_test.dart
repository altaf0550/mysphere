import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/transactions/data/models/transaction_model.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

Transaction _txn({
  required SpendFrom spendFrom,
  PaymentMethod method = PaymentMethod.cash,
}) {
  return Transaction(
    uuid: 't1',
    title: 'Tea',
    amount: 40,
    type: TransactionType.expense,
    categoryId: 'food',
    date: DateTime(2026, 9, 24),
    paymentMethod: method,
    spendFrom: spendFrom,
  );
}

void main() {
  test('salary cash expense hits Available', () {
    expect(_txn(spendFrom: SpendFrom.salary).hitsSalaryBudget, isTrue);
  });

  test('savings and pass-through expenses skip Available', () {
    expect(_txn(spendFrom: SpendFrom.savings).hitsSalaryBudget, isFalse);
    expect(_txn(spendFrom: SpendFrom.passThrough).hitsSalaryBudget, isFalse);
  });

  test('card expense never hits salary even if marked salary', () {
    expect(
      _txn(
        spendFrom: SpendFrom.salary,
        method: PaymentMethod.card,
      ).hitsSalaryBudget,
      isFalse,
    );
  });

  test('parseSpendFrom defaults old records to salary', () {
    expect(parseSpendFrom(null), SpendFrom.salary);
    expect(parseSpendFrom('savings'), SpendFrom.savings);
    expect(parseSpendFrom('passThrough'), SpendFrom.passThrough);
  });
}
