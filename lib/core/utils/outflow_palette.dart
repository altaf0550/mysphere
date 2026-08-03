import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_colors.dart';

class OutflowSlice {
  const OutflowSlice({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;
}

/// Shared outflow buckets used by Home chart and Analytics.
List<OutflowSlice> buildOutflowSlices({
  required double spend,
  required double cardBills,
  required double given,
  required double debtPaid,
  required double invested,
  required double goals,
}) {
  const colors = <String, Color>{
    'Spend': AppColors.outflowSpend,
    'Card bills': AppColors.outflowCardBills,
    'Given': AppColors.outflowGiven,
    'Debt paid': AppColors.outflowDebt,
    'Invested': AppColors.outflowInvested,
    'Goals': AppColors.outflowGoals,
  };

  final raw = <(String, double)>[
    ('Spend', spend),
    ('Card bills', cardBills),
    ('Given', given),
    ('Debt paid', debtPaid),
    ('Invested', invested),
    ('Goals', goals),
  ];

  return [
    for (final row in raw)
      if (row.$2 > 0.009)
        OutflowSlice(
          label: row.$1,
          amount: row.$2,
          color: colors[row.$1]!,
        ),
  ];
}
