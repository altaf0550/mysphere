import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/coming_up/domain/coming_up_forecast.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

void main() {
  final anchor = DateTime(2026, 9);
  final october = DateTime(2026, 10, 5);

  test('forecast month is the month after the one on Home', () {
    expect(forecastMonthAfter(anchor), DateTime(2026, 10));
    expect(repeatLookbackMonths(DateTime(2026, 10)), [
      DateTime(2026, 7),
      DateTime(2026, 8),
      DateTime(2026, 9),
    ]);
  });

  test('borrowed EMI due next month counts as you pay', () {
    final forecast = buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: [
          _emi(
            uuid: 'borrow-rent',
            person: 'Landlord',
            direction: LendDirection.borrowed,
            due: october,
            amount: 18000,
          ),
        ],
        transactions: const [],
      ),
    );

    expect(forecast.youPay, hasLength(1));
    expect(forecast.youPay.single.person, 'Landlord');
    expect(forecast.youPay.single.amount, 18000);
    expect(forecast.youPayTotal, 18000);
    expect(forecast.comesToYou, isEmpty);
    expect(forecast.passThrough, isEmpty);
  });

  test('lent EMI due next month counts as comes to you', () {
    final forecast = buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: [
          _emi(
            uuid: 'lent-friend',
            person: 'Asha',
            direction: LendDirection.lent,
            due: october,
            amount: 4000,
          ),
        ],
        transactions: const [],
      ),
    );

    expect(forecast.comesToYou, hasLength(1));
    expect(forecast.comesToYou.single.person, 'Asha');
    expect(forecast.comesToYou.single.amount, 4000);
    expect(forecast.comesInTotal, 4000);
    expect(forecast.youPay, isEmpty);
    expect(forecast.passThrough, isEmpty);
  });

  test('linked lent and borrowed pair is only pass-through', () {
    final forecast = buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: [
          _emi(
            uuid: 'lent-chand',
            person: 'Chand',
            direction: LendDirection.lent,
            due: october,
            amount: 37194,
            item: 'chand tv',
            linkedBorrowedRecordId: 'borrow-indus',
          ),
          _emi(
            uuid: 'borrow-indus',
            person: 'IndusInd',
            direction: LendDirection.borrowed,
            due: october,
            amount: 37194,
            item: 'chand tv',
          ),
          _emi(
            uuid: 'own-emi',
            person: 'Bike loan',
            direction: LendDirection.borrowed,
            due: october,
            amount: 2500,
          ),
        ],
        transactions: const [],
      ),
    );

    expect(forecast.passThrough, hasLength(1));
    expect(forecast.passThrough.single.collectFrom, 'Chand');
    expect(forecast.passThrough.single.payTo, 'IndusInd');
    expect(forecast.passThrough.single.collectAmount, 37194);
    expect(forecast.passThrough.single.payAmount, 37194);
    expect(forecast.passThrough.single.net, 0);
    expect(forecast.youPay.map((line) => line.person), ['Bike loan']);
    expect(forecast.comesToYou, isEmpty);
    expect(forecast.youPayTotal, 2500);
    expect(forecast.comesInTotal, 0);
    expect(forecast.passThroughTotal, 37194);
  });

  test('card EMI is inside the statement, not a second you-pay', () {
    final forecast = buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: [
          _emi(
            uuid: 'card-emi',
            person: 'IndusInd',
            direction: LendDirection.borrowed,
            due: october,
            amount: 8000,
            creditCardId: 'card-1',
          ),
        ],
        transactions: const [],
      ),
    );

    expect(forecast.youPay, isEmpty);
    expect(forecast.passThrough, isEmpty);
  });

  test('rent in the last 3 months is predicted and a one-off is not', () {
    final forecast = buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: const [],
        transactions: [
          for (final month in [7, 8, 9])
            _expense(
              uuid: 'rent-$month',
              title: month == 8 ? '  rent ' : 'Rent',
              amount: month == 9 ? 15500 : 15000,
              categoryId: 'housing',
              date: DateTime(2026, month, 2),
            ),
          _expense(
            uuid: 'gift',
            title: 'Birthday gift',
            amount: 2000,
            categoryId: 'shopping',
            date: DateTime(2026, 8, 12),
          ),
          for (final month in [7, 8, 9])
            _expense(
              uuid: 'card-rent-$month',
              title: 'Rent',
              amount: 15000,
              categoryId: 'housing',
              date: DateTime(2026, month, 2),
              paymentMethod: PaymentMethod.card,
            ),
          _expense(
            uuid: 'savings-rent',
            title: 'Rent',
            amount: 15000,
            categoryId: 'housing',
            date: DateTime(2026, 7, 3),
            spendFrom: SpendFrom.savings,
          ),
          _expense(
            uuid: 'pass-rent',
            title: 'Rent',
            amount: 15000,
            categoryId: 'housing',
            date: DateTime(2026, 8, 3),
            spendFrom: SpendFrom.passThrough,
          ),
        ],
      ),
    );

    expect(forecast.likelyExpenses, hasLength(1));
    expect(forecast.likelyExpenses.single.title, 'Rent');
    expect(forecast.likelyExpenses.single.categoryId, 'housing');
    expect(forecast.likelyExpenses.single.monthsSeen, 3);
    expect(forecast.likelyExpenses.single.amount, 15500);
    expect(
      forecast.likelyExpenses.map((row) => row.title),
      isNot(contains('Birthday gift')),
    );
  });
}

LendRecord _emi({
  required String uuid,
  required String person,
  required LendDirection direction,
  required DateTime due,
  required double amount,
  String? item,
  String? linkedBorrowedRecordId,
  String? creditCardId,
}) {
  return LendRecord(
    uuid: uuid,
    personName: person,
    totalAmount: amount,
    paidAmount: 0,
    direction: direction,
    status: LendStatus.pending,
    kind: LendRecordKind.emi,
    itemName: item,
    date: DateTime(2026, 1, 1),
    monthlyEmiAmount: amount,
    totalInstallments: 1,
    installments: [EmiInstallment(number: 1, baseEmi: amount, dueDate: due)],
    linkedBorrowedRecordId: linkedBorrowedRecordId,
    creditCardId: creditCardId,
  );
}

Transaction _expense({
  required String uuid,
  required String title,
  required double amount,
  required String categoryId,
  required DateTime date,
  PaymentMethod paymentMethod = PaymentMethod.cash,
  SpendFrom spendFrom = SpendFrom.salary,
}) {
  return Transaction(
    uuid: uuid,
    title: title,
    amount: amount,
    type: TransactionType.expense,
    categoryId: categoryId,
    date: date,
    paymentMethod: paymentMethod,
    spendFrom: spendFrom,
  );
}
