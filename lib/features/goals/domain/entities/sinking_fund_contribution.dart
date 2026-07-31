class SinkingFundContribution {
  const SinkingFundContribution({
    required this.uuid,
    required this.amount,
    required this.date,
    this.note,
  });

  final String uuid;
  final double amount;
  final DateTime date;
  final String? note;

  Map<String, dynamic> toMap() => {
        'uuid': uuid,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory SinkingFundContribution.fromMap(Map<String, dynamic> map) {
    return SinkingFundContribution(
      uuid: map['uuid'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
    );
  }
}
