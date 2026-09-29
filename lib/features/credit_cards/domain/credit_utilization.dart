/// How full a card or shared limit is. A reminder only — it never blocks a
/// purchase, payment, or edit.
enum CreditUtilizationBand {
  ideal('Ideal'),
  good('Good'),
  average('Average'),
  acceptable('Acceptable'),
  risky('Risky'),
  danger('Danger');

  const CreditUtilizationBand(this.label);

  final String label;
}

/// Band for [utilization], where 0 is empty and 1 is exactly at the limit.
///
/// Ranges use the rounded percent so the word matches the number on screen:
/// 0–15 Ideal, 16–35 Good, 36–55 Average, 56–80 Acceptable, 81–100 Risky,
/// above 100 Danger. Returns null when [utilization] is not a real ratio.
CreditUtilizationBand? creditUtilizationBand(double utilization) {
  if (!utilization.isFinite || utilization < 0) return null;
  if (utilization > 1) return CreditUtilizationBand.danger;
  final percent = (utilization * 100).round();
  if (percent <= 15) return CreditUtilizationBand.ideal;
  if (percent <= 35) return CreditUtilizationBand.good;
  if (percent <= 55) return CreditUtilizationBand.average;
  if (percent <= 80) return CreditUtilizationBand.acceptable;
  return CreditUtilizationBand.risky;
}

/// One-line reminder such as `32% · Good`. Null when [effectiveLimit] is
/// missing or not positive, so the UI can hide the bar instead of showing
/// `0% · Ideal`.
String? creditUtilizationReminder({
  required double utilization,
  required double effectiveLimit,
}) {
  if (!effectiveLimit.isFinite || effectiveLimit <= 0) return null;
  final band = creditUtilizationBand(utilization);
  if (band == null) return null;
  final percent = (utilization * 100).round();
  return '$percent% · ${band.label}';
}
