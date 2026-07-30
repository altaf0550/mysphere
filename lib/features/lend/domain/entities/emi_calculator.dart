enum EmiCalcMode { fromTotal, fromMonthlyEmi }

enum EmiAdjustmentKind { none, charge, discount }

class EmiSetupInput {
  const EmiSetupInput({
    required this.mode,
    required this.primaryAmount,
    required this.installments,
    this.adjustmentKind = EmiAdjustmentKind.none,
    this.adjustmentAmount = 0,
  });

  final EmiCalcMode mode;
  final double primaryAmount;
  final int installments;
  final EmiAdjustmentKind adjustmentKind;
  final double adjustmentAmount;

  double get signedAdjustment => switch (adjustmentKind) {
        EmiAdjustmentKind.charge => adjustmentAmount.abs(),
        EmiAdjustmentKind.discount => -adjustmentAmount.abs(),
        EmiAdjustmentKind.none => 0,
      };
}

class EmiSetupResult {
  const EmiSetupResult({
    required this.mode,
    required this.totalAmount,
    required this.monthlyEmi,
    required this.installmentAmounts,
    required this.installments,
    required this.baseSubtotal,
    required this.signedAdjustment,
    required this.adjustmentKind,
    required this.adjustmentAmount,
  });

  final EmiCalcMode mode;
  final double totalAmount;
  final double monthlyEmi;
  final List<double> installmentAmounts;
  final int installments;
  final double baseSubtotal;
  final double signedAdjustment;
  final EmiAdjustmentKind adjustmentKind;
  final double adjustmentAmount;

  bool get isValid =>
      installments > 0 && totalAmount > 0 && monthlyEmi > 0;

  double get firstEmi =>
      installmentAmounts.isEmpty ? monthlyEmi : installmentAmounts.first;
}

EmiSetupResult? calculateEmiSetup(EmiSetupInput input) {
  if (input.installments <= 0 || input.primaryAmount <= 0) return null;

  final signed = input.signedAdjustment;
  final count = input.installments;

  switch (input.mode) {
    case EmiCalcMode.fromTotal:
      final total = input.primaryAmount;
      if (total <= 0) return null;
      final baseSubtotal = total - signed;
      if (baseSubtotal <= 0) return null;
      final monthly = double.parse((baseSubtotal / count).toStringAsFixed(2));
      final amounts = _buildInstallmentsWithFirstAdjustment(
        monthly: monthly,
        count: count,
        signedAdjustment: signed,
      );
      return EmiSetupResult(
        mode: input.mode,
        totalAmount: total,
        monthlyEmi: monthly,
        installmentAmounts: amounts,
        installments: count,
        baseSubtotal: baseSubtotal,
        signedAdjustment: signed,
        adjustmentKind: input.adjustmentKind,
        adjustmentAmount: input.adjustmentAmount,
      );
    case EmiCalcMode.fromMonthlyEmi:
      final monthly = input.primaryAmount;
      final baseSubtotal = monthly * count;
      final total = baseSubtotal + signed;
      if (total <= 0) return null;
      final amounts = _buildInstallmentsWithFirstAdjustment(
        monthly: monthly,
        count: count,
        signedAdjustment: signed,
      );
      return EmiSetupResult(
        mode: input.mode,
        totalAmount: total,
        monthlyEmi: monthly,
        installmentAmounts: amounts,
        installments: count,
        baseSubtotal: baseSubtotal,
        signedAdjustment: signed,
        adjustmentKind: input.adjustmentKind,
        adjustmentAmount: input.adjustmentAmount,
      );
  }
}

List<double> _buildInstallmentsWithFirstAdjustment({
  required double monthly,
  required int count,
  required double signedAdjustment,
}) {
  if (count <= 0) return [];
  return List.generate(count, (index) {
    final amount = index == 0 ? monthly + signedAdjustment : monthly;
    return double.parse(amount.toStringAsFixed(2));
  });
}

String formatEmiAmount(double value) {
  if (value == 0) return '';
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);
}
