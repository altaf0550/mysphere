import 'package:mysphere/core/constants/app_constants.dart';

Map<String, dynamic> investmentToMap({
  required String uuid,
  required String name,
  required InvestmentType type,
  required double investedAmount,
  required double currentValue,
  required DateTime lastUpdated,
}) {
  return {
    'uuid': uuid,
    'name': name,
    'type': type.name,
    'investedAmount': investedAmount,
    'currentValue': currentValue,
    'lastUpdated': lastUpdated.toIso8601String(),
    'createdAt': DateTime.now().toIso8601String(),
  };
}

InvestmentType parseInvestmentType(String value) =>
    InvestmentType.values.byName(value);
