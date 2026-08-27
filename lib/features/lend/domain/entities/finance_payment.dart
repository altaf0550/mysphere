class FinancePayment {
  const FinancePayment({
    required this.uuid,
    required this.date,
    required this.amount,
    this.interestPortion = 0,
    this.principalPortion = 0,
    this.principalAfter = 0,
    this.unpaidInterestAfter = 0,
    this.note,
  });

  final String uuid;
  final DateTime date;
  final double amount;
  final double interestPortion;
  final double principalPortion;
  final double principalAfter;
  final double unpaidInterestAfter;
  final String? note;

  FinancePayment copyWith({
    DateTime? date,
    double? amount,
    double? interestPortion,
    double? principalPortion,
    double? principalAfter,
    double? unpaidInterestAfter,
    String? note,
    bool clearNote = false,
  }) {
    return FinancePayment(
      uuid: uuid,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      interestPortion: interestPortion ?? this.interestPortion,
      principalPortion: principalPortion ?? this.principalPortion,
      principalAfter: principalAfter ?? this.principalAfter,
      unpaidInterestAfter: unpaidInterestAfter ?? this.unpaidInterestAfter,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toMap() => {
        'uuid': uuid,
        'date': date.toIso8601String(),
        'amount': amount,
        'interestPortion': interestPortion,
        'principalPortion': principalPortion,
        'principalAfter': principalAfter,
        'unpaidInterestAfter': unpaidInterestAfter,
        'note': note,
      };

  factory FinancePayment.fromMap(Map<String, dynamic> map) {
    return FinancePayment(
      uuid: map['uuid'] as String? ?? '',
      date: DateTime.parse(map['date'] as String),
      amount: (map['amount'] as num).toDouble(),
      interestPortion: (map['interestPortion'] as num?)?.toDouble() ?? 0,
      principalPortion: (map['principalPortion'] as num?)?.toDouble() ?? 0,
      principalAfter: (map['principalAfter'] as num?)?.toDouble() ?? 0,
      unpaidInterestAfter:
          (map['unpaidInterestAfter'] as num?)?.toDouble() ?? 0,
      note: map['note'] as String?,
    );
  }
}
