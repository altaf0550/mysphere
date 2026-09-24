import 'package:mysphere/core/constants/app_constants.dart';

class SipPayment {
  const SipPayment({
    required this.date,
    required this.amount,
    this.addedToCurrent = true,
    this.addedToInvested = true,
  });

  final DateTime date;
  final double amount;

  /// Whether this installment was already added into [Investment.currentValue].
  final bool addedToCurrent;

  /// Whether this installment was already added into [Investment.investedAmount].
  final bool addedToInvested;

  SipPayment copyWith({
    DateTime? date,
    double? amount,
    bool? addedToCurrent,
    bool? addedToInvested,
  }) {
    return SipPayment(
      date: date ?? this.date,
      amount: amount ?? this.amount,
      addedToCurrent: addedToCurrent ?? this.addedToCurrent,
      addedToInvested: addedToInvested ?? this.addedToInvested,
    );
  }
}

class Investment {
  const Investment({
    required this.uuid,
    required this.name,
    required this.type,
    required this.plan,
    required this.investedAmount,
    required this.currentValue,
    required this.lastUpdated,
    this.investedDate,
    this.sipStartDate,
    this.sipPayDay,
    this.currentSipAmount,
    this.sipStatus = SipStatus.live,
    this.sipPayments = const [],
    this.savingsPlace,
    this.id,
  });

  final int? id;
  final String uuid;
  final String name;
  final InvestmentType type;
  final InvestmentPlan plan;

  /// Running total invested (includes recorded SIP payments).
  final double investedAmount;
  final double currentValue;
  final DateTime lastUpdated;
  final DateTime? investedDate;
  final DateTime? sipStartDate;

  /// Day of month (1–28) when the live SIP is paid each month.
  final int? sipPayDay;

  /// Scheduled monthly SIP amount (setup). Actual payments live in [sipPayments].
  final double? currentSipAmount;
  final SipStatus sipStatus;
  final List<SipPayment> sipPayments;

  /// Cash in hand vs bank / post office. Only set for [InvestmentType.savings].
  final SavingsPlace? savingsPlace;

  /// Same as [investedAmount] — kept for call sites.
  double get totalInvested => investedAmount;

  double get totalSipPaid =>
      sipPayments.fold<double>(0, (sum, p) => sum + p.amount);

  double get gainLoss => currentValue - totalInvested;
  double get gainLossPercent =>
      totalInvested > 0 ? (gainLoss / totalInvested) * 100 : 0;
  bool get isProfit => gainLoss >= 0;
  bool get isSip => plan == InvestmentPlan.sip;
  bool get isSipLive => isSip && sipStatus == SipStatus.live;
  bool get isSavings => type == InvestmentType.savings;

  bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  SipPayment? paymentInMonth(DateTime month) {
    for (final p in sipPayments) {
      if (isSameMonth(p.date, month)) return p;
    }
    return null;
  }

  bool hasPaymentInMonth(DateTime month) => paymentInMonth(month) != null;

  double sipPaidInMonth(DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return sipPaidBetween(start, end);
  }

  /// Sum of SIP installments with dates in [start, end).
  double sipPaidBetween(DateTime start, DateTime end) {
    double total = 0;
    for (final p in sipPayments) {
      final d = DateTime(p.date.year, p.date.month, p.date.day);
      if (!d.isBefore(start) && d.isBefore(end)) {
        total += p.amount;
      }
    }
    return total;
  }

  /// Folds legacy SIP payments into invested when sync flags are missing.
  Investment syncedSipTotals() {
    if (!isSip || sipPayments.isEmpty) return this;

    double investedAdd = 0;
    var changed = false;
    final payments = <SipPayment>[];

    for (final p in sipPayments) {
      if (!p.addedToInvested) {
        investedAdd += p.amount;
        payments.add(p.copyWith(addedToInvested: true));
        changed = true;
      } else {
        payments.add(p);
      }
    }

    if (!changed) return this;
    return copyWith(
      investedAmount: investedAmount + investedAdd,
      sipPayments: payments,
      lastUpdated: DateTime.now(),
    );
  }

  /// Add, take out, or set the current savings balance.
  Investment applySavingsMovement({
    required SavingsMovement kind,
    required double amount,
    DateTime? lastUpdated,
  }) {
    final now = lastUpdated ?? DateTime.now();
    switch (kind) {
      case SavingsMovement.deposit:
        return copyWith(
          investedAmount: investedAmount + amount,
          currentValue: currentValue + amount,
          lastUpdated: now,
        );
      case SavingsMovement.withdraw:
        final nextSaved = investedAmount - amount;
        final nextCurrent = currentValue - amount;
        return copyWith(
          investedAmount: nextSaved < 0 ? 0 : nextSaved,
          currentValue: nextCurrent < 0 ? 0 : nextCurrent,
          lastUpdated: now,
        );
      case SavingsMovement.setBalance:
        return copyWith(currentValue: amount, lastUpdated: now);
    }
  }

  Investment copyWith({
    String? name,
    InvestmentType? type,
    InvestmentPlan? plan,
    double? investedAmount,
    double? currentValue,
    DateTime? lastUpdated,
    DateTime? investedDate,
    DateTime? sipStartDate,
    int? sipPayDay,
    double? currentSipAmount,
    SipStatus? sipStatus,
    List<SipPayment>? sipPayments,
    SavingsPlace? savingsPlace,
    bool clearInvestedDate = false,
    bool clearSipStartDate = false,
    bool clearSipPayDay = false,
    bool clearCurrentSipAmount = false,
    bool clearSavingsPlace = false,
  }) {
    return Investment(
      id: id,
      uuid: uuid,
      name: name ?? this.name,
      type: type ?? this.type,
      plan: plan ?? this.plan,
      investedAmount: investedAmount ?? this.investedAmount,
      currentValue: currentValue ?? this.currentValue,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      investedDate: clearInvestedDate
          ? null
          : (investedDate ?? this.investedDate),
      sipStartDate: clearSipStartDate
          ? null
          : (sipStartDate ?? this.sipStartDate),
      sipPayDay: clearSipPayDay ? null : (sipPayDay ?? this.sipPayDay),
      currentSipAmount: clearCurrentSipAmount
          ? null
          : (currentSipAmount ?? this.currentSipAmount),
      sipStatus: sipStatus ?? this.sipStatus,
      sipPayments: sipPayments ?? this.sipPayments,
      savingsPlace: clearSavingsPlace
          ? null
          : (savingsPlace ?? this.savingsPlace),
    );
  }
}
