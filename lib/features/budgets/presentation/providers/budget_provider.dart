import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

final categoryBudgetsProvider = StreamProvider<List<CategoryBudget>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(budgetRepositoryProvider).watchAll();
});

final categoryDisciplineProvider =
    Provider<AsyncValue<List<CategoryDiscipline>>>((ref) {
  final dashboard = ref.watch(dashboardProvider);
  final budgets = ref.watch(categoryBudgetsProvider);

  if (dashboard.isLoading || budgets.isLoading) {
    return const AsyncValue.loading();
  }
  if (dashboard.hasError) {
    return AsyncValue.error(dashboard.error!, dashboard.stackTrace!);
  }
  if (budgets.hasError) {
    return AsyncValue.error(budgets.error!, budgets.stackTrace!);
  }

  final breakdown = dashboard.value!.categoryBreakdown;
  final budgetMap = {
    for (final b in budgets.value!) b.categoryId: b.monthlyLimit,
  };

  final rows = AppCategories.expense.map((cat) {
    return CategoryDiscipline(
      categoryId: cat.id,
      spent: breakdown[cat.id] ?? 0,
      limit: budgetMap[cat.id],
    );
  }).toList()
    ..sort((a, b) {
      // Over budget first, then highest spend.
      if (a.isOver != b.isOver) return a.isOver ? -1 : 1;
      return b.spent.compareTo(a.spent);
    });

  return AsyncValue.data(rows);
});

class BudgetController {
  BudgetController(this._ref);
  final Ref _ref;

  Future<bool> setLimit(String categoryId, double monthlyLimit) async {
    if (monthlyLimit < 0) return false;
    final result = await _ref.read(budgetRepositoryProvider).upsert(
          CategoryBudget(
            categoryId: categoryId,
            monthlyLimit: monthlyLimit,
            updatedAt: DateTime.now(),
          ),
        );
    return result.isRight();
  }

  Future<bool> clearLimit(String categoryId) async {
    final result = await _ref.read(budgetRepositoryProvider).delete(categoryId);
    return result.isRight();
  }
}

final budgetControllerProvider = Provider<BudgetController>((ref) {
  return BudgetController(ref);
});
