/// What a finance receipt is meant to settle.
enum FinancePaymentApplyTo {
  /// Interest first, leftover to principal.
  interest,

  /// Principal first. Interest already due stays due; if principal hits zero,
  /// no further interest is added.
  principal,

  /// Same as interest-first. Kept for older receipts that had no kind.
  auto,
}

class FinancePayment {
  const FinancePayment({
    required this.uuid,
    required this.date,
    required this.amount,
    this.applyTo = FinancePaymentApplyTo.auto,
    this.interestPortion = 0,
    this.principalPortion = 0,
    this.principalAfter = 0,
    this.unpaidInterestAfter = 0,
    this.note,
  });

  final String uuid;
  final DateTime date;
  final double amount;
  final FinancePaymentApplyTo applyTo;
  final double interestPortion;
  final double principalPortion;
  final double principalAfter;
  final double unpaidInterestAfter;
  final String? note;

  bool get isPrincipalFirst => applyTo == FinancePaymentApplyTo.principal;

  String get kindLabel => switch (applyTo) {
    FinancePaymentApplyTo.principal => 'Principal',
    FinancePaymentApplyTo.interest => 'Interest',
    FinancePaymentApplyTo.auto => 'Payment',
  };

  FinancePayment copyWith({
    DateTime? date,
    double? amount,
    FinancePaymentApplyTo? applyTo,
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
      applyTo: applyTo ?? this.applyTo,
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
    'applyTo': applyTo.name,
    'interestPortion': interestPortion,
    'principalPortion': principalPortion,
    'principalAfter': principalAfter,
    'unpaidInterestAfter': unpaidInterestAfter,
    'note': note,
  };

  factory FinancePayment.fromMap(Map<String, dynamic> map) {
    final applyTo = switch (map['applyTo'] as String?) {
      'principal' => FinancePaymentApplyTo.principal,
      'interest' => FinancePaymentApplyTo.interest,
      _ => FinancePaymentApplyTo.auto,
    };
    return FinancePayment(
      uuid: map['uuid'] as String? ?? '',
      date: DateTime.parse(map['date'] as String),
      amount: (map['amount'] as num).toDouble(),
      applyTo: applyTo,
      interestPortion: (map['interestPortion'] as num?)?.toDouble() ?? 0,
      principalPortion: (map['principalPortion'] as num?)?.toDouble() ?? 0,
      principalAfter: (map['principalAfter'] as num?)?.toDouble() ?? 0,
      unpaidInterestAfter:
          (map['unpaidInterestAfter'] as num?)?.toDouble() ?? 0,
      note: map['note'] as String?,
    );
  }
}
