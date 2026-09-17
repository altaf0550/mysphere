import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/tools/domain/interest_calculator.dart';

void main() {
  group('local rupee simple', () {
    test('₹10,000 at ₹2/100 for 30 leftover days is ₹200', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 1, 31),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 2,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.localPeriod.months, 0);
      expect(quote.localPeriod.leftoverDays, 30);
      expect(quote.interest, 200);
      expect(quote.payable, 10200);
      expect(quote.effectiveAnnualPercent, 24);
    });

    test('exact month-anniversary is one full month, not 31/30', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 2, 1),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 2,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.localPeriod.months, 1);
      expect(quote.localPeriod.leftoverDays, 0);
      expect(quote.days, 31);
      expect(quote.interest, 200);
    });

    test('₹10,000 at ₹1.50/100 is 1 month + 14 leftover days', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 2, 15),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 1.5,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.localPeriod.months, 1);
      expect(quote.localPeriod.leftoverDays, 14);
      // 150 + 10000 * 0.015 * 14/30 = 150 + 70
      expect(quote.interest, 220);
    });

    test('₹1L at ₹3 from 3 Mar to 16 Sep matches Split & Lend', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 100000,
          startDate: DateTime(2026, 3, 3),
          endDate: DateTime(2026, 9, 16),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 3,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.localPeriod.months, 6);
      expect(quote.localPeriod.leftoverDays, 13);
      expect(quote.days, 197);
      expect(quote.chargedPeriodLabel, '6 months + 13 days');
      // 6 × 3000 + 100000 × 0.03 × 13/30 = 18000 + 1300
      expect(quote.interest, 19300);
      expect(quote.payable, 119300);
    });
  });

  group('local rupee compound', () {
    test('two month-anniversaries compound ₹2/100', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 3, 1),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 2,
          method: InterestMethod.compound,
        ),
      );

      expect(quote.localPeriod.months, 2);
      expect(quote.localPeriod.leftoverDays, 0);
      expect(quote.interest, 404);
      expect(quote.payable, 10404);
    });

    test('one month plus leftover days compounds then simples', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 2, 15),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 2,
          method: InterestMethod.compound,
        ),
      );

      expect(quote.localPeriod.months, 1);
      expect(quote.localPeriod.leftoverDays, 14);
      // 200 + 10200 * 0.02 * 14/30 = 200 + 95.20
      expect(quote.interest, 295.20);
    });
  });

  group('bank percent', () {
    test('simple 8% for a 365-day year is ₹8,000 on ₹1L', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 100000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2027, 1, 1),
          rateKind: InterestRateKind.percentPerAnnum,
          rate: 8,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.days, 365);
      expect(quote.interest, 8000);
      expect(quote.payable, 108000);
    });

    test('yearly compound for one year matches simple', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 100000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2027, 1, 1),
          rateKind: InterestRateKind.percentPerAnnum,
          rate: 8,
          method: InterestMethod.compound,
          frequency: CompoundFrequency.yearly,
        ),
      );

      expect(quote.interest, 8000);
    });

    test('quarterly compound for one year uses (1+r/4)^4', () {
      final expected = 100000 * (math.pow(1 + 0.08 / 4, 4) - 1);
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 100000,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2027, 1, 1),
          rateKind: InterestRateKind.percentPerAnnum,
          rate: 8,
          method: InterestMethod.compound,
          frequency: CompoundFrequency.quarterly,
        ),
      );

      expect(quote.interest, closeTo(expected, 0.01));
      expect(quote.payable, closeTo(100000 + expected, 0.01));
    });
  });

  group('edges', () {
    test('end before start yields zero interest', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 10000,
          startDate: DateTime(2026, 2, 1),
          endDate: DateTime(2026, 1, 1),
          rateKind: InterestRateKind.rupeePerHundred,
          rate: 2,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.days, 0);
      expect(quote.interest, 0);
      expect(quote.payable, 10000);
    });

    test('zero principal yields empty quote', () {
      final quote = calculateInterest(
        InterestCalculationInput(
          principal: 0,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 2, 1),
          rateKind: InterestRateKind.percentPerAnnum,
          rate: 8,
          method: InterestMethod.simple,
        ),
      );

      expect(quote.isEmpty, isTrue);
      expect(quote.interest, 0);
    });
  });

  group('localRupeePeriod', () {
    test('3 Mar to 16 Sep is 6 months + 13 leftover days', () {
      final period = localRupeePeriod(
        DateTime(2026, 3, 3),
        DateTime(2026, 9, 16),
      );
      expect(period.months, 6);
      expect(period.leftoverDays, 13);
      expect(period.calendarDays, 197);
      expect(
        localRupeeSimpleInterest(
          principal: 100000,
          ratePerHundredPerMonth: 3,
          from: DateTime(2026, 3, 3),
          to: DateTime(2026, 9, 16),
        ),
        19300,
      );
    });
  });
}
