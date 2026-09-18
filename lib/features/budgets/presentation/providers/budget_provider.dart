import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/core/utils/async_loading.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

final categoryBudgetsProvider = StreamProvider<List<CategoryBudget>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(budgetRepositoryProvider).watchAll();
});

final budgetSavingsProvider = StreamProvider<BudgetSavings>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(BudgetSavings.empty());
  return ref.watch(budgetRepositoryProvider).watchSavings();
});

final budgetMonthProvider = StreamProvider<BudgetMonth?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  final month = ref.watch(selectedMonthProvider);
  final key = budgetMonthKey(month);
  return ref.watch(budgetRepositoryProvider).watchMonth(key);
});

final categoryDisciplineProvider =
    Provider<AsyncValue<List<CategoryDiscipline>>>((ref) {
      final view = ref.watch(monthBudgetViewProvider);
      return view.whenData((v) => v.categories);
    });

final monthBudgetViewProvider = Provider<AsyncValue<MonthBudgetView>>((ref) {
  final dashboard = ref.watch(dashboardProvider);
  final period = ref.watch(budgetMonthProvider);
  final savings = ref.watch(budgetSavingsProvider);
  final month = ref.watch(selectedMonthProvider);

  if (isInitialAsyncLoading(dashboard) ||
      isInitialAsyncLoading(period) ||
      isInitialAsyncLoading(savings)) {
    return const AsyncValue.loading();
  }
  if (dashboard.hasError) {
    return AsyncValue.error(dashboard.error!, dashboard.stackTrace!);
  }
  if (period.hasError) {
    return AsyncValue.error(period.error!, period.stackTrace!);
  }
  if (savings.hasError) {
    return AsyncValue.error(savings.error!, savings.stackTrace!);
  }

  final breakdown = dashboard.value!.categoryBreakdown;
  final monthPeriod = period.value;
  final savingsValue = savings.value ?? BudgetSavings.empty();

  // Live plan uses this month's salary allocation only (not defaults).
  final rows =
      AppCategories.expense.map((cat) {
        final allocated = monthPeriod?.allocations[cat.id];
        return CategoryDiscipline(
          categoryId: cat.id,
          spent: breakdown[cat.id] ?? 0,
          limit: allocated,
        );
      }).toList()..sort((a, b) {
        if (a.isOver != b.isOver) return a.isOver ? -1 : 1;
        final aHas = a.limit != null;
        final bHas = b.limit != null;
        if (aHas != bHas) return aHas ? -1 : 1;
        return b.spent.compareTo(a.spent);
      });

  final allocationMap = {
    for (final r in rows)
      if (r.limit != null && r.limit! > 0) r.categoryId: r.limit!,
  };
  final spentMap = {for (final r in rows) r.categoryId: r.spent};

  final settlement = settleBudgetMonth(
    allocations: allocationMap,
    spentByCategory: spentMap,
    savingsBalance: savingsValue.balance,
    salaryAmount: monthPeriod?.salaryAmount ?? 0,
  );

  return AsyncValue.data(
    MonthBudgetView(
      monthKey: budgetMonthKey(month),
      period: monthPeriod,
      savings: savingsValue,
      categories: rows,
      projectedSpare: settlement.spare,
      projectedOverspend: settlement.overspend,
      projectedCoveredFromSavings: settlement.coveredFromSavings,
      projectedUncoveredOverspend:
          settlement.overspend - settlement.coveredFromSavings,
      savingsIfSettledNow: settlement.savingsAfter,
    ),
  );
});

class BudgetController {
  BudgetController(this._ref);
  final Ref _ref;

  Future<bool> setLimit(String categoryId, double monthlyLimit) async {
    if (monthlyLimit < 0) return false;
    final result = await _ref
        .read(budgetRepositoryProvider)
        .upsert(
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

  Future<bool> saveDefaultAllocations(Map<String, double> allocations) async {
    for (final entry in allocations.entries) {
      if (entry.value <= 0) {
        await clearLimit(entry.key);
      } else {
        final ok = await setLimit(entry.key, entry.value);
        if (!ok) return false;
      }
    }
    return true;
  }

  Future<String?> allocateSalary({
    required DateTime month,
    required double salaryAmount,
    required Map<String, double> allocations,
    bool saveAsDefaults = true,
  }) async {
    if (salaryAmount <= 0) return 'Enter your salary amount.';
    final cleaned = <String, double>{
      for (final e in allocations.entries)
        if (e.value > 0) e.key: e.value,
    };
    final total = cleaned.values.fold(0.0, (s, v) => s + v);
    if (cleaned.isEmpty) {
      return 'Allocate salary to at least one category.';
    }
    if (total > salaryAmount + 0.009) {
      return 'Category total cannot exceed salary.';
    }

    // Only settle months before today's calendar month — never because the
    // user peeked at a future month in the switcher.
    await ensurePastMonthsSettled();

    final key = budgetMonthKey(month);
    final existing = await _ref.read(budgetRepositoryProvider).getMonth(key);
    final current = existing.fold((l) => null, (r) => r);
    if (current?.closed == true) {
      final reopen = await _ref
          .read(budgetRepositoryProvider)
          .reopenMonth(current!);
      if (reopen.isLeft()) {
        return reopen.fold((l) => l.message, (_) => null);
      }
    }

    final period = BudgetMonth(
      monthKey: key,
      salaryAmount: salaryAmount,
      allocations: cleaned,
      closed: false,
      updatedAt: DateTime.now(),
    );

    final result = await _ref
        .read(budgetRepositoryProvider)
        .allocateMonth(month: period);
    if (result.isLeft()) {
      return result.fold((l) => l.message, (_) => null);
    }

    if (saveAsDefaults) {
      await saveDefaultAllocations(cleaned);
    }
    return null;
  }

  /// Edit one category envelope for the selected month.
  Future<String?> updateCategoryAllocation({
    required DateTime month,
    required String categoryId,
    required double amount,
  }) async {
    if (amount < 0) return 'Amount cannot be negative.';

    final key = budgetMonthKey(month);
    final existing = await _ref.read(budgetRepositoryProvider).getMonth(key);
    var period = existing.fold((l) => null, (r) => r);
    if (period == null) {
      return 'Allocate this month’s salary first.';
    }

    if (period.closed) {
      final reopen = await _ref
          .read(budgetRepositoryProvider)
          .reopenMonth(period);
      final reopened = reopen.fold<BudgetMonth?>((l) => null, (r) => r);
      if (reopened == null) {
        return reopen.fold(
          (l) => l.message,
          (_) => 'Could not reopen this month.',
        );
      }
      period = reopened;
    }

    final next = Map<String, double>.from(period.allocations);
    if (amount <= 0) {
      next.remove(categoryId);
    } else {
      next[categoryId] = amount;
    }

    if (next.isEmpty) {
      return 'Keep at least one category allocated, or edit the full plan.';
    }

    return allocateSalary(
      month: month,
      salaryAmount: period.salaryAmount,
      allocations: next,
      saveAsDefaults: true,
    );
  }

  Future<String?> closeSelectedMonth() async {
    final month = _ref.read(selectedMonthProvider);
    return closeMonth(month);
  }

  Future<String?> closeMonth(DateTime month) async {
    final key = budgetMonthKey(month);
    final existing = await _ref.read(budgetRepositoryProvider).getMonth(key);
    final period = existing.fold((l) => null, (r) => r);
    if (period == null) return 'Allocate salary for this month first.';
    if (period.closed) return null;

    final spent = await _spentByCategory(month);
    final result = await _ref
        .read(budgetRepositoryProvider)
        .closeMonth(month: period, spentByCategory: spent);
    return result.fold((l) => l.message, (_) => null);
  }

  Future<void> ensurePastMonthsSettled() async {
    final cutoff = AppDateUtils.startOfMonth(DateTime.now());
    var cursor = previousBudgetMonth(cutoff);
    var nullStreak = 0;
    for (var i = 0; i < 24; i++) {
      if (!cursor.isBefore(cutoff)) break;
      final key = budgetMonthKey(cursor);
      final result = await _ref.read(budgetRepositoryProvider).getMonth(key);
      final period = result.fold((l) => null, (r) => r);
      if (period == null) {
        nullStreak++;
        if (nullStreak >= 3) break;
      } else {
        nullStreak = 0;
        if (!period.closed) {
          final spent = await _spentByCategory(cursor);
          await _ref
              .read(budgetRepositoryProvider)
              .closeMonth(month: period, spentByCategory: spent);
        }
      }
      cursor = previousBudgetMonth(cursor);
    }
  }

  @Deprecated('Use ensurePastMonthsSettled')
  Future<void> ensurePreviousMonthsClosed({required DateTime before}) async {
    await ensurePastMonthsSettled();
  }

  Future<void> normalizeSavings() async {
    await _ref.read(budgetRepositoryProvider).normalizeSavingsLedger();
    await ensurePastMonthsSettled();
  }

  Future<Map<String, double>> _spentByCategory(DateTime month) async {
    final result = await _ref
        .read(transactionRepositoryProvider)
        .getByMonth(month);
    return result.fold((_) => <String, double>{}, (list) {
      final map = <String, double>{};
      for (final tx in list) {
        if (!tx.hitsSalaryBudget) continue;
        map[tx.categoryId] = (map[tx.categoryId] ?? 0) + tx.amount;
      }
      return map;
    });
  }

  Future<double> salaryIncomeForMonth(DateTime month) async {
    final result = await _ref
        .read(transactionRepositoryProvider)
        .getByMonth(month);
    return result.fold((_) => 0, (list) {
      var sum = 0.0;
      for (final tx in list) {
        if (tx.type != TransactionType.income) continue;
        if (tx.categoryId == 'salary') sum += tx.amount;
      }
      return sum;
    });
  }
}

final budgetControllerProvider = Provider<BudgetController>((ref) {
  return BudgetController(ref);
});

/// Settles only months before today's calendar month, then repairs savings.
final budgetAutoSettleProvider = FutureProvider.autoDispose<void>((ref) async {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return;
  // selectedMonth is watched so switching months still re-runs normalize,
  // but settlement cutoff is always "today" — never the peeked month.
  ref.watch(selectedMonthProvider);
  await ref.read(budgetControllerProvider).normalizeSavings();
});
