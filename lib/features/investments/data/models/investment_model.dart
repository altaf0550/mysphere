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
  int? sipPayDay,
  double? currentSipAmount,
  SipStatus sipStatus = SipStatus.live,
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
    'sipPayDay': sipPayDay,
    'currentSipAmount': currentSipAmount,
    'sipStatus': sipStatus.name,
    'createdAt': DateTime.now().toIso8601String(),
  };
}

InvestmentType parseInvestmentType(String value) =>
    InvestmentType.values.byName(value);

InvestmentPlan parseInvestmentPlan(String? value) {
  if (value == null || value.isEmpty) return InvestmentPlan.oneTime;
  return InvestmentPlan.values.byName(value);
}

SipStatus parseSipStatus(String? value) {
  if (value == null || value.isEmpty) return SipStatus.live;
  return SipStatus.values.byName(value);
}

int? parseSipPayDay(Map<String, dynamic> map) {
  final raw = map['sipPayDay'];
  if (raw is num) {
    return raw.toInt().clamp(1, 28);
  }
  // Migrate older sipEndDate → day-of-month if present.
  final legacy = map['sipEndDate'];
  if (legacy is String && legacy.isNotEmpty) {
    try {
      return DateTime.parse(legacy).day.clamp(1, 28);
    } catch (_) {}
  }
  return null;
}
