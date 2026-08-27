import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';

void main() {
  group('reducing-balance rupee interest', () {
    test('₹2L at ₹3/100, 20 days, ₹20k payment cuts interest first', () {
      final start = DateTime(2026, 1, 1);
      final paidOn = DateTime(2026, 1, 21); // 20 days later
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: paidOn,
            amount: 20000,
          ),
        ],
      );

      expect(payments, hasLength(1));
      expect(payments.first.interestPortion, 4000);
      expect(payments.first.principalPortion, 16000);
      expect(payments.first.principalAfter, 184000);
      expect(payments.first.unpaidInterestAfter, 0);
    });

    test('next interest uses remaining principal', () {
      final start = DateTime(2026, 1, 1);
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: DateTime(2026, 1, 21),
            amount: 20000,
          ),
          FinancePayment(
            uuid: 'p2',
            date: DateTime(2026, 2, 5),
            amount: 15000,
          ),
        ],
      );

      // 15 days on 1,84,000: 184000 * 0.03 * (15/30) = 2760
      expect(payments.last.interestPortion, 2760);
      expect(payments.last.principalPortion, 12240);
      expect(payments.last.principalAfter, 171760);
    });

    test('payment smaller than accrued interest leaves unpaid interest', () {
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: DateTime(2026, 1, 1),
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: DateTime(2026, 1, 21),
            amount: 2000,
          ),
        ],
      );

      expect(payments.first.interestPortion, 2000);
      expect(payments.first.principalPortion, 0);
      expect(payments.first.principalAfter, 200000);
      expect(payments.first.unpaidInterestAfter, 2000);
    });

    test('accrued interest uses 30-day month', () {
      expect(
        financeAccruedInterest(
          outstandingPrincipal: 200000,
          ratePerHundredPerMonth: 3,
          days: 20,
        ),
        4000,
      );
      expect(financeAccrualDays(DateTime(2026, 1, 1), DateTime(2026, 1, 21)), 20);
    });
  });

  group('finance setup tenure', () {
    final start = DateTime(2026, 1, 1);

    test('reducing balance allows empty tenure', () {
      final result = calculateFinanceSetup(
        principalAmount: 200000,
        ratePerHundredPerMonth: 1.5,
        tenureMonths: null,
        style: FinanceRepaymentStyle.reducingBalance,
        startDate: start,
      );
      expect(result, isNotNull);
      expect(result!.isOpenEnded, isTrue);
      expect(result.schedule, isEmpty);
      expect(result.monthlyInterestAmount, 3000);
    });

    test('reducing balance with tenure keeps projection but no installment grid',
        () {
      final result = calculateFinanceSetup(
        principalAmount: 200000,
        ratePerHundredPerMonth: 3,
        tenureMonths: 12,
        style: FinanceRepaymentStyle.reducingBalance,
        startDate: start,
      );
      expect(result, isNotNull);
      expect(result!.isOpenEnded, isFalse);
      expect(result.schedule, isEmpty);
      expect(result.totalInterestAmount, 72000);
    });

    test('legacy styles still require tenure', () {
      expect(
        calculateFinanceSetup(
          principalAmount: 200000,
          ratePerHundredPerMonth: 3,
          tenureMonths: null,
          style: FinanceRepaymentStyle.interestOnlyThenPrincipal,
          startDate: start,
        ),
        isNull,
      );
      final withTenure = calculateFinanceSetup(
        principalAmount: 200000,
        ratePerHundredPerMonth: 3,
        tenureMonths: 12,
        style: FinanceRepaymentStyle.interestOnlyThenPrincipal,
        startDate: start,
      );
      expect(withTenure, isNotNull);
      expect(withTenure!.schedule, hasLength(12));
    });
  });
}
