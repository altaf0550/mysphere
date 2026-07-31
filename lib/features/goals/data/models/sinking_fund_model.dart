import 'package:mysphere/features/goals/domain/entities/sinking_fund_contribution.dart';

Map<String, dynamic> sinkingFundToMap({
  required String uuid,
  required String name,
  required double targetAmount,
  required double savedAmount,
  required DateTime targetDate,
  String? description,
  String? iconName,
  List<SinkingFundContribution> contributions = const [],
}) {
  return {
    'uuid': uuid,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'targetDate': targetDate.toIso8601String(),
    'description': description,
    'iconName': iconName,
    'contributions': contributions.map((c) => c.toMap()).toList(),
    'createdAt': DateTime.now().toIso8601String(),
  };
}

List<SinkingFundContribution> parseContributions(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .map(
        (e) => SinkingFundContribution.fromMap(
          Map<String, dynamic>.from(e as Map),
        ),
      )
      .toList();
}
