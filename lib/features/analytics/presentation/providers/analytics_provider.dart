import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';

class AnalyticsData {
  const AnalyticsData({
    required this.income,
    required this.expense,
    required this.categoryBreakdown,
    required this.lentRecovery,
    required this.lentTotal,
  });

  final double income;
  final double expense;
  final Map<String, double> categoryBreakdown;
  final double lentRecovery;
  final double lentTotal;

  double get surplus => income - expense;
  double get lentRecoveryPercent =>
      lentTotal > 0 ? lentRecovery / lentTotal : 0;
}

final analyticsProvider = Provider<AsyncValue<AnalyticsData>>((ref) {
  final dashboard = ref.watch(dashboardProvider);
  final lends = ref.watch(lendRecordsProvider);

  if (dashboard.isLoading || lends.isLoading) {
    return const AsyncValue.loading();
  }
  if (dashboard.hasError) {
    return AsyncValue.error(dashboard.error!, dashboard.stackTrace!);
  }
  if (lends.hasError) {
    return AsyncValue.error(lends.error!, lends.stackTrace!);
  }

  final summary = dashboard.value!;
  final records = lends.value!;

  double lentTotal = 0;
  double lentRecovery = 0;
  for (final r in records.where((r) => r.isLent)) {
    lentTotal += r.totalAmount;
    lentRecovery += r.paidAmount;
  }

  return AsyncValue.data(AnalyticsData(
    income: summary.totalIncome,
    expense: summary.totalExpense,
    categoryBreakdown: summary.categoryBreakdown,
    lentRecovery: lentRecovery,
    lentTotal: lentTotal,
  ));
});
