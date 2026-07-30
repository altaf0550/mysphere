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
    this.currentSipAmount,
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
  final double? currentSipAmount;

  double get gainLoss => currentValue - investedAmount;
  double get gainLossPercent =>
      investedAmount > 0 ? (gainLoss / investedAmount) * 100 : 0;
  bool get isProfit => gainLoss >= 0;

  Investment copyWith({
    String? name,
    InvestmentType? type,
    InvestmentPlan? plan,
    double? investedAmount,
    double? currentValue,
    DateTime? lastUpdated,
    DateTime? investedDate,
    DateTime? sipStartDate,
    double? currentSipAmount,
    bool clearInvestedDate = false,
    bool clearSipStartDate = false,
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
      currentSipAmount: clearCurrentSipAmount
          ? null
          : (currentSipAmount ?? this.currentSipAmount),
    );
  }
}
