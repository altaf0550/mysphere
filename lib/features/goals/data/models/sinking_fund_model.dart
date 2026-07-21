Map<String, dynamic> sinkingFundToMap({
  required String uuid,
  required String name,
  required double targetAmount,
  required double savedAmount,
  required DateTime targetDate,
  String? description,
  String? iconName,
}) {
  return {
    'uuid': uuid,
    'name': name,
    'targetAmount': targetAmount,
    'savedAmount': savedAmount,
    'targetDate': targetDate.toIso8601String(),
    'description': description,
    'iconName': iconName,
    'createdAt': DateTime.now().toIso8601String(),
  };
}
