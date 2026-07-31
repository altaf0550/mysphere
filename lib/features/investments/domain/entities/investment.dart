import 'package:mysphere/core/constants/app_constants.dart';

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
    this.id,
  });

  final int? id;
  final String uuid;
  final String name;
  final InvestmentType type;
  final InvestmentPlan plan;
  final double investedAmount;
  final double currentValue;
  final DateTime lastUpdated;
  final DateTime? investedDate;
  final DateTime? sipStartDate;

  /// Day of month (1–28) when the live SIP is paid each month.
  final int? sipPayDay;
  final double? currentSipAmount;
  final SipStatus sipStatus;

  double get gainLoss => currentValue - investedAmount;
  double get gainLossPercent =>
      investedAmount > 0 ? (gainLoss / investedAmount) * 100 : 0;
  bool get isProfit => gainLoss >= 0;
  bool get isSip => plan == InvestmentPlan.sip;
  bool get isSipLive => isSip && sipStatus == SipStatus.live;

  /// Whether SIP amount should count as outflow in [month] (year-month).
  bool isSipActiveInMonth(DateTime month) {
    if (!isSip || !isSipLive || (currentSipAmount ?? 0) <= 0) return false;
    final monthStart = DateTime(month.year, month.month);
    final start = sipStartDate ?? investedDate ?? lastUpdated;
    final startMonth = DateTime(start.year, start.month);
    return !monthStart.isBefore(startMonth);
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
    bool clearInvestedDate = false,
    bool clearSipStartDate = false,
    bool clearSipPayDay = false,
    bool clearCurrentSipAmount = false,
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
      investedDate: clearInvestedDate ? null : (investedDate ?? this.investedDate),
      sipStartDate: clearSipStartDate ? null : (sipStartDate ?? this.sipStartDate),
      sipPayDay: clearSipPayDay ? null : (sipPayDay ?? this.sipPayDay),
      currentSipAmount: clearCurrentSipAmount
          ? null
          : (currentSipAmount ?? this.currentSipAmount),
      sipStatus: sipStatus ?? this.sipStatus,
    );
  }
}
