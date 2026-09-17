import 'dart:math' as math;

import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';

/// How the rate is quoted.
enum InterestRateKind {
  /// Local / informal: ₹R on every ₹100 each 30-day month.
  rupeePerHundred,

  /// Bank / NBFC: percent per annum.
  percentPerAnnum,
}

/// How interest is applied over the period.
enum InterestMethod {
  /// Flat / simple — interest on the original principal only.
  simple,

  /// Interest is added to the principal and then earns interest.
  compound,
}

/// Bank compounding cadence. Local rupee compounding is always a 30-day month.
enum CompoundFrequency { monthly, quarterly, halfYearly, yearly }

extension CompoundFrequencyX on CompoundFrequency {
  int get periodsPerYear => switch (this) {
    CompoundFrequency.monthly => 12,
    CompoundFrequency.quarterly => 4,
    CompoundFrequency.halfYearly => 2,
    CompoundFrequency.yearly => 1,
  };

  String get label => switch (this) {
    CompoundFrequency.monthly => 'Monthly',
    CompoundFrequency.quarterly => 'Quarterly',
    CompoundFrequency.halfYearly => 'Half-yearly',
    CompoundFrequency.yearly => 'Yearly',
  };

  String get shortLabel => switch (this) {
    CompoundFrequency.monthly => 'monthly',
    CompoundFrequency.quarterly => 'quarterly',
    CompoundFrequency.halfYearly => 'half-yearly',
    CompoundFrequency.yearly => 'yearly',
  };
}

class InterestCalculationInput {
  const InterestCalculationInput({
    required this.principal,
    required this.startDate,
    required this.endDate,
    required this.rateKind,
    required this.rate,
    required this.method,
    this.frequency = CompoundFrequency.monthly,
  });

  final double principal;
  final DateTime startDate;
  final DateTime endDate;
  final InterestRateKind rateKind;
  final double rate;
  final InterestMethod method;
  final CompoundFrequency frequency;
}

class CalendarSpan {
  const CalendarSpan({this.years = 0, this.months = 0, this.days = 0});

  final int years;
  final int months;
  final int days;

  bool get isZero => years == 0 && months == 0 && days == 0;

  String get label {
    final parts = <String>[];
    if (years > 0) parts.add(years == 1 ? '1 year' : '$years years');
    if (months > 0) parts.add(months == 1 ? '1 month' : '$months months');
    if (days > 0) parts.add(days == 1 ? '1 day' : '$days days');
    if (parts.isEmpty) return '0 days';
    return parts.join(' ');
  }
}

class InterestQuote {
  const InterestQuote({
    required this.principal,
    required this.interest,
    required this.payable,
    required this.days,
    required this.span,
    required this.localPeriod,
    required this.rateKind,
    required this.rate,
    required this.method,
    required this.frequency,
    required this.effectiveAnnualPercent,
    required this.rateExplanation,
    required this.formula,
  });

  final double principal;
  final double interest;
  final double payable;

  /// Actual calendar days between the two dates (start not counted).
  final int days;
  final CalendarSpan span;

  /// Local ₹ counting: month-anniversaries + leftover days.
  final LocalRupeePeriod localPeriod;
  final InterestRateKind rateKind;
  final double rate;
  final InterestMethod method;
  final CompoundFrequency frequency;
  final double effectiveAnnualPercent;
  final String rateExplanation;
  final String formula;

  bool get isEmpty => principal <= 0 || days <= 0 || rate <= 0;

  /// The period that was actually used to charge interest.
  String get chargedPeriodLabel => rateKind == InterestRateKind.rupeePerHundred
      ? localPeriod.chargedLabel
      : (days == 1 ? '1 day' : '$days days');
}

/// Bank year used for % p.a. quotes. Local rupee still uses a 30-day month.
const int interestDaysPerYear = 365;

CalendarSpan calendarSpanBetween(DateTime from, DateTime to) {
  final a = financeDateOnly(from);
  final b = financeDateOnly(to);
  if (!b.isAfter(a)) return const CalendarSpan();

  var years = b.year - a.year;
  var months = b.month - a.month;
  var days = b.day - a.day;
  if (days < 0) {
    months -= 1;
    days += DateTime(b.year, b.month, 0).day;
  }
  if (months < 0) {
    years -= 1;
    months += 12;
  }
  return CalendarSpan(years: years, months: months, days: days);
}

InterestQuote calculateInterest(InterestCalculationInput input) {
  final days = financeAccrualDays(input.startDate, input.endDate);
  final span = calendarSpanBetween(input.startDate, input.endDate);
  final localPeriod = localRupeePeriod(input.startDate, input.endDate);
  final principal = input.principal;
  final rate = input.rate;

  InterestQuote quote({
    required double interest,
    required double payable,
    required double shownPrincipal,
  }) {
    return InterestQuote(
      principal: shownPrincipal,
      interest: interest,
      payable: payable,
      days: days,
      span: span,
      localPeriod: localPeriod,
      rateKind: input.rateKind,
      rate: rate,
      method: input.method,
      frequency: input.frequency,
      effectiveAnnualPercent: roundFinanceMoney(_effectiveAnnualPercent(input)),
      rateExplanation: _rateExplanation(input),
      formula: _formula(input, days: days, localPeriod: localPeriod),
    );
  }

  if (principal <= 0 || rate <= 0 || days <= 0) {
    return quote(
      interest: 0,
      payable: principal > 0 ? roundFinanceMoney(principal) : 0,
      shownPrincipal: principal < 0 ? 0 : principal,
    );
  }

  final interest = switch (input.rateKind) {
    InterestRateKind.rupeePerHundred => _rupeeInterest(
      principal: principal,
      ratePerHundred: rate,
      period: localPeriod,
      compound: input.method == InterestMethod.compound,
    ),
    InterestRateKind.percentPerAnnum => _bankInterest(
      principal: principal,
      percentPerAnnum: rate,
      days: days,
      compound: input.method == InterestMethod.compound,
      frequency: input.frequency,
    ),
  };

  final roundedInterest = roundFinanceMoney(interest);
  final roundedPrincipal = roundFinanceMoney(principal);

  return quote(
    interest: roundedInterest,
    payable: roundFinanceMoney(roundedPrincipal + roundedInterest),
    shownPrincipal: roundedPrincipal,
  );
}

double _rupeeInterest({
  required double principal,
  required double ratePerHundred,
  required LocalRupeePeriod period,
  required bool compound,
}) {
  if (!compound) {
    final monthly = roundFinanceMoney(principal * (ratePerHundred / 100));
    final leftover = financeAccruedInterest(
      outstandingPrincipal: principal,
      ratePerHundredPerMonth: ratePerHundred,
      days: period.leftoverDays,
    );
    return roundFinanceMoney(monthly * period.months + leftover);
  }

  var balance = principal;
  final factor = 1 + ratePerHundred / 100;
  for (var i = 0; i < period.months; i++) {
    balance = roundFinanceMoney(balance * factor);
  }
  final leftover = period.leftoverDays == 0
      ? 0.0
      : financeAccruedInterest(
          outstandingPrincipal: balance,
          ratePerHundredPerMonth: ratePerHundred,
          days: period.leftoverDays,
        );
  return roundFinanceMoney((balance - principal) + leftover);
}

double _bankInterest({
  required double principal,
  required double percentPerAnnum,
  required int days,
  required bool compound,
  required CompoundFrequency frequency,
}) {
  final years = days / interestDaysPerYear;
  if (!compound) {
    return principal * (percentPerAnnum / 100) * years;
  }
  final n = frequency.periodsPerYear;
  return principal * (math.pow(1 + percentPerAnnum / 100 / n, n * years) - 1);
}

double _effectiveAnnualPercent(InterestCalculationInput input) {
  if (input.rate <= 0) return 0;
  if (input.rateKind == InterestRateKind.rupeePerHundred) {
    if (input.method == InterestMethod.compound) {
      return (math.pow(1 + input.rate / 100, 12) - 1) * 100;
    }
    return input.rate * 12;
  }
  if (input.method == InterestMethod.compound) {
    final n = input.frequency.periodsPerYear;
    return (math.pow(1 + input.rate / 100 / n, n) - 1) * 100;
  }
  return input.rate;
}

String _rateExplanation(InterestCalculationInput input) {
  if (input.rateKind == InterestRateKind.rupeePerHundred) {
    final rupee = _prettyRate(input.rate);
    return '₹$rupee on every ₹100 each month, on the start-date anniversary';
  }
  final pct = _prettyRate(input.rate);
  if (input.method == InterestMethod.compound) {
    return '$pct% per year, compounded ${input.frequency.shortLabel}';
  }
  return '$pct% per year, simple';
}

String _formula(
  InterestCalculationInput input, {
  required int days,
  required LocalRupeePeriod localPeriod,
}) {
  final p = _prettyRate(input.principal);
  final r = _prettyRate(input.rate);
  if (input.rateKind == InterestRateKind.rupeePerHundred) {
    final months = localPeriod.months;
    final leftover = localPeriod.leftoverDays;
    if (input.method == InterestMethod.compound) {
      return 'Compound ₹$r / ₹100 each month-anniversary'
          '${leftover > 0 ? ', then $leftover leftover days' : ''}';
    }
    if (months > 0 && leftover > 0) {
      return '(₹$p × $r/100 × $months months) + (₹$p × $r/100 × $leftover/30)';
    }
    if (months > 0) {
      return '₹$p × $r/100 × $months months';
    }
    return '₹$p × ($r / 100) × ($leftover / 30)';
  }
  if (input.method == InterestMethod.compound) {
    final n = input.frequency.periodsPerYear;
    return '₹$p × (1 + $r% / $n)^( $n × $days / 365 )';
  }
  return '₹$p × $r% × $days / 365';
}

String _prettyRate(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  final one = value.toStringAsFixed(1);
  if (double.parse(one) == value) return one;
  return value.toStringAsFixed(2);
}
