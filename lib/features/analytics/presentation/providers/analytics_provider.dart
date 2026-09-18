import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/core/utils/async_loading.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';

class AnalyticsData {
  const AnalyticsData({
    required this.income,
    required this.expense,
    required this.cardBills,
    required this.investmentOutflow,
    required this.debtPaid,
    required this.debtDue,
    required this.sinkingOutflow,
    required this.lentOut,
    required this.borrowedOwed,
    required this.lentRecovery,
    required this.lentTotal,
    required this.categoryBreakdown,
    required this.discipline,
  });

  final double income;
  final double expense;
  final double cardBills;
  final double investmentOutflow;
  final double debtPaid;
  final double debtDue;
  final double sinkingOutflow;
  final double lentOut;
  final double borrowedOwed;
  final double lentRecovery;
  final double lentTotal;
  final Map<String, double> categoryBreakdown;
  final List<CategoryDiscipline> discipline;

  double get totalOutflow =>
      expense +
      cardBills +
      lentOut +
      debtPaid +
      investmentOutflow +
      sinkingOutflow;
  double get available => income - totalOutflow;
  double get lentRecoveryPercent =>
      lentTotal > 0 ? lentRecovery / lentTotal : 0;

  int get overBudgetCount =>
      discipline.where((d) => d.status == BudgetDisciplineStatus.over).length;

  int get underBudgetCount =>
      discipline.where((d) => d.status == BudgetDisciplineStatus.under).length;

  int get trackedBudgetCount =>
      discipline.where((d) => d.status != BudgetDisciplineStatus.unset).length;
}

final analyticsProvider = Provider<AsyncValue<AnalyticsData>>((ref) {
  final dashboard = ref.watch(dashboardProvider);
  final lends = ref.watch(lendRecordsProvider);
  final discipline = ref.watch(categoryDisciplineProvider);

  if (isInitialAsyncLoading(dashboard) ||
      isInitialAsyncLoading(lends) ||
      isInitialAsyncLoading(discipline)) {
    return const AsyncValue.loading();
  }
  if (dashboard.hasError) {
    return AsyncValue.error(dashboard.error!, dashboard.stackTrace!);
  }
  if (lends.hasError) {
    return AsyncValue.error(lends.error!, lends.stackTrace!);
  }
  if (discipline.hasError) {
    return AsyncValue.error(discipline.error!, discipline.stackTrace!);
  }

  final summary = dashboard.value!;
  final records = lends.value!;

  double lentTotal = 0;
  double lentRecovery = 0;
  for (final r in records.where((r) => r.isLent)) {
    lentTotal += r.totalAmount;
    lentRecovery += r.paidAmount;
  }

  return AsyncValue.data(
    AnalyticsData(
      income: summary.totalIncome,
      expense: summary.totalExpense,
      cardBills: summary.cardBillsPaidThisMonth,
      investmentOutflow: summary.investmentOutflow,
      debtPaid: summary.debtPaidThisMonth,
      debtDue: summary.debtDueThisMonth,
      sinkingOutflow: summary.sinkingOutflow,
      lentOut: summary.lentOutThisMonth,
      borrowedOwed: summary.totalBorrowedOwed,
      lentRecovery: lentRecovery,
      lentTotal: lentTotal,
      categoryBreakdown: summary.categoryBreakdown,
      discipline: discipline.value!,
    ),
  );
});
