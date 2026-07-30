import 'package:mysphere/core/constants/app_constants.dart';

Map<String, dynamic> investmentToMap({
  required String uuid,
  required String name,
  required InvestmentType type,
  required InvestmentPlan plan,
  required double investedAmount,
  required double currentValue,
  required DateTime lastUpdated,
  DateTime? investedDate,
  DateTime? sipStartDate,
  double? currentSipAmount,
}) {
  return {
    'uuid': uuid,
    'name': name,
    'type': type.name,
    'plan': plan.name,
    'investedAmount': investedAmount,
    'currentValue': currentValue,
    'lastUpdated': lastUpdated.toIso8601String(),
    'investedDate': investedDate?.toIso8601String(),
    'sipStartDate': sipStartDate?.toIso8601String(),
    'currentSipAmount': currentSipAmount,
    'createdAt': DateTime.now().toIso8601String(),
  };
}

InvestmentType parseInvestmentType(String value) =>
    InvestmentType.values.byName(value);

InvestmentPlan parseInvestmentPlan(String? value) {
  if (value == null || value.isEmpty) return InvestmentPlan.oneTime;
  return InvestmentPlan.values.byName(value);
}
