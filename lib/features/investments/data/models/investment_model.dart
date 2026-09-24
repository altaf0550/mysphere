import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';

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
  List<SipPayment> sipPayments = const [],
  SavingsPlace? savingsPlace,
}) {
  return {
    'uuid': uuid,
    'name': name,
    'type': type.name,
    'plan': plan.name,
    if (savingsPlace != null) 'savingsPlace': savingsPlace.name,
    'investedAmount': investedAmount,
    'currentValue': currentValue,
    'lastUpdated': lastUpdated.toIso8601String(),
    'investedDate': investedDate?.toIso8601String(),
    'sipStartDate': sipStartDate?.toIso8601String(),
    'sipPayDay': sipPayDay,
    'currentSipAmount': currentSipAmount,
    'sipStatus': sipStatus.name,
    'sipPayments': [
      for (final p in sipPayments)
        {
          'date': p.date.toIso8601String(),
          'amount': p.amount,
          'addedToCurrent': p.addedToCurrent,
          'addedToInvested': p.addedToInvested,
        },
    ],
    'createdAt': DateTime.now().toIso8601String(),
  };
}

List<SipPayment> parseSipPayments(dynamic raw) {
  if (raw is! List) return const [];
  final out = <SipPayment>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final amountRaw = map['amount'];
    final amount = amountRaw is num
        ? amountRaw.toDouble()
        : double.tryParse('$amountRaw');
    if (amount == null) continue;

    DateTime? date;
    final dateRaw = map['date'];
    if (dateRaw is String && dateRaw.isNotEmpty) {
      try {
        date = DateTime.parse(dateRaw);
      } catch (_) {}
    } else if (dateRaw is DateTime) {
      date = dateRaw;
    }
    if (date == null) continue;

    final addedRaw = map['addedToCurrent'];
    final addedToCurrent = addedRaw is bool ? addedRaw : false;
    final investedRaw = map['addedToInvested'];
    // Older payments were only reflected in the UI total, not investedAmount.
    final addedToInvested = investedRaw is bool ? investedRaw : false;

    out.add(
      SipPayment(
        date: DateTime(date.year, date.month, date.day, 12),
        amount: amount,
        addedToCurrent: addedToCurrent,
        addedToInvested: addedToInvested,
      ),
    );
  }
  out.sort((a, b) => a.date.compareTo(b.date));
  return out;
}

InvestmentType parseInvestmentType(String? value) {
  if (value == null || value.isEmpty) return InvestmentType.mutualFund;
  try {
    return InvestmentType.values.byName(value);
  } catch (_) {
    return InvestmentType.mutualFund;
  }
}

SavingsPlace? parseSavingsPlace(String? value) {
  if (value == null || value.isEmpty) return null;
  try {
    return SavingsPlace.values.byName(value);
  } catch (_) {
    return null;
  }
}

InvestmentPlan parseInvestmentPlan(String? value) {
  if (value == null || value.isEmpty) return InvestmentPlan.oneTime;
  final normalized = value.trim().toLowerCase();
  if (normalized == 'sip') return InvestmentPlan.sip;
  if (normalized == 'onetime' || normalized == 'one_time') {
    return InvestmentPlan.oneTime;
  }
  try {
    return InvestmentPlan.values.byName(value);
  } catch (_) {
    return InvestmentPlan.oneTime;
  }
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
