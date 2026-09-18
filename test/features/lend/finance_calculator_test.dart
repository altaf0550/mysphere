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
        payments: [FinancePayment(uuid: 'p1', date: paidOn, amount: 20000)],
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
          FinancePayment(uuid: 'p2', date: DateTime(2026, 2, 5), amount: 15000),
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
          FinancePayment(uuid: 'p1', date: DateTime(2026, 1, 21), amount: 2000),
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
      expect(
        financeAccrualDays(DateTime(2026, 1, 1), DateTime(2026, 1, 21)),
        20,
      );
    });

    test('unpaid loan keeps charging until today, past every due date', () {
      // Taken 4 Mar; 6 month-ends pass; 12 extra days → 16 Sep.
      final start = DateTime(2026, 3, 4);
      final asOf = DateTime(2026, 9, 16);
      final days = financeAccrualDays(start, asOf);
      expect(days, 196);

      final ledger = snapshotFinanceLedger(
        originalPrincipal: 100000,
        ratePerHundredPerMonth: 2,
        startDate: start,
        payments: const [],
        asOf: asOf,
      );
      // 100000 * 0.02 * (196/30) = 13066.67
      expect(ledger.accrualDays, 196);
      expect(ledger.accruedInterest, 13066.67);
      expect(ledger.amountDue, 113066.67);
      expect(ledger.isSettled, isFalse);
    });

    test('a round-off payment smaller than payable is allowed', () {
      final start = DateTime(2026, 3, 4);
      final paidOn = DateTime(2026, 9, 16);
      final payments = replayFinancePayments(
        originalPrincipal: 100000,
        ratePerHundredPerMonth: 2,
        startDate: start,
        payments: [FinancePayment(uuid: 'p1', date: paidOn, amount: 113000)],
      );

      expect(payments.first.amount, 113000);
      expect(payments.first.interestPortion, 13066.67);
      expect(payments.first.principalPortion, 99933.33);
      expect(payments.first.principalAfter, 66.67);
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

    test(
      'reducing balance with tenure keeps projection but no installment grid',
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
      },
    );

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

    test('interest continues for 12 days after a 6-month schedule ends', () {
      final schedule = buildFinanceSchedule(
        principalAmount: 100000,
        ratePerHundredPerMonth: 2,
        tenureMonths: 6,
        style: FinanceRepaymentStyle.interestOnlyThenPrincipal,
        startDate: DateTime(2026, 3, 4),
      );
      final extra = financePostScheduleInterest(
        originalPrincipal: 100000,
        ratePerHundredPerMonth: 2,
        schedule: schedule,
        asOf: DateTime(2026, 9, 16),
      );
      expect(
        financeDaysPastScheduleEnd(
          schedule: schedule,
          asOf: DateTime(2026, 9, 16),
        ),
        12,
      );
      // 100000 * 0.02 * (12/30) = 800
      expect(extra, 800);
    });

    test('round-off suggestions skip the exact figure', () {
      expect(financeRoundOffSuggestions(113066.67), [113100, 113000]);
      expect(financeRoundOffSuggestions(50), isEmpty);
    });
  });

  group('principal vs interest receipts', () {
    final start = DateTime(2026, 1, 1);
    final day20 = DateTime(2026, 1, 21);

    test('paying the whole principal leaves only pending interest', () {
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: day20,
            amount: 200000,
            applyTo: FinancePaymentApplyTo.principal,
          ),
        ],
      );

      expect(payments.first.principalPortion, 200000);
      expect(payments.first.interestPortion, 0);
      expect(payments.first.principalAfter, 0);
      expect(payments.first.unpaidInterestAfter, 4000);

      final later = snapshotFinanceLedger(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: payments,
        asOf: DateTime(2026, 3, 1),
      );
      expect(later.principalCleared, isTrue);
      expect(later.interestOnlyRemaining, isTrue);
      expect(later.accruedInterest, 0);
      expect(later.pendingInterest, 4000);
      expect(later.amountDue, 4000);
      expect(later.isSettled, isFalse);
    });

    test(
      'partial principal reduces the base; later interest uses what is left',
      () {
        final payments = replayFinancePayments(
          originalPrincipal: 200000,
          ratePerHundredPerMonth: 3,
          startDate: start,
          payments: [
            FinancePayment(
              uuid: 'p1',
              date: day20,
              amount: 50000,
              applyTo: FinancePaymentApplyTo.principal,
            ),
            FinancePayment(
              uuid: 'p2',
              date: DateTime(2026, 2, 5),
              amount: 6250,
              applyTo: FinancePaymentApplyTo.interest,
            ),
          ],
        );

        expect(payments.first.principalPortion, 50000);
        expect(payments.first.principalAfter, 150000);
        expect(payments.first.unpaidInterestAfter, 4000);

        // 15 days on 1,50,000: 150000 * 0.03 * (15/30) = 2250
        // plus unpaid 4000 = 6250 interest due, paid in full.
        expect(payments.last.interestPortion, 6250);
        expect(payments.last.principalPortion, 0);
        expect(payments.last.principalAfter, 150000);
        expect(payments.last.unpaidInterestAfter, 0);
      },
    );

    test('interest-only payment does not cut principal', () {
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: day20,
            amount: 4000,
            applyTo: FinancePaymentApplyTo.interest,
          ),
        ],
      );

      expect(payments.first.interestPortion, 4000);
      expect(payments.first.principalPortion, 0);
      expect(payments.first.principalAfter, 200000);
      expect(payments.first.unpaidInterestAfter, 0);
    });

    test('principal leftover can still clear pending interest', () {
      final payments = replayFinancePayments(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: [
          FinancePayment(
            uuid: 'p1',
            date: day20,
            amount: 204000,
            applyTo: FinancePaymentApplyTo.principal,
          ),
        ],
      );

      expect(payments.first.principalPortion, 200000);
      expect(payments.first.interestPortion, 4000);
      expect(payments.first.principalAfter, 0);
      expect(payments.first.unpaidInterestAfter, 0);

      final later = snapshotFinanceLedger(
        originalPrincipal: 200000,
        ratePerHundredPerMonth: 3,
        startDate: start,
        payments: payments,
        asOf: DateTime(2026, 3, 1),
      );
      expect(later.isSettled, isTrue);
      expect(later.accruedInterest, 0);
    });
  });
}
