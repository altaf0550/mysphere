import 'package:mysphere/core/constants/app_constants.dart';

class Investment {
  const Investment({
    required this.uuid,
    required this.name,
    required this.type,
    required this.investedAmount,
    required this.currentValue,
    required this.lastUpdated,
    this.id,
  });

  final int? id;
  final String uuid;
  final String name;
  final InvestmentType type;
  final double investedAmount;
  final double currentValue;
  final DateTime lastUpdated;

  double get gainLoss => currentValue - investedAmount;
  double get gainLossPercent =>
      investedAmount > 0 ? (gainLoss / investedAmount) * 100 : 0;
  bool get isProfit => gainLoss >= 0;

  Investment copyWith({
    String? name,
    InvestmentType? type,
    double? investedAmount,
    double? currentValue,
    DateTime? lastUpdated,
  }) {
    return Investment(
      id: id,
      uuid: uuid,
      name: name ?? this.name,
      type: type ?? this.type,
      investedAmount: investedAmount ?? this.investedAmount,
      currentValue: currentValue ?? this.currentValue,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
