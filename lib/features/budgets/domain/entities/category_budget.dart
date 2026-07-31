class CategoryBudget {
  const CategoryBudget({
    required this.categoryId,
    required this.monthlyLimit,
    required this.updatedAt,
  });

  /// Default monthly allocation for this category (salary envelope template).
  final String categoryId;
  final double monthlyLimit;
  final DateTime updatedAt;

  CategoryBudget copyWith({
    double? monthlyLimit,
    DateTime? updatedAt,
  }) {
    return CategoryBudget(
      categoryId: categoryId,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'categoryId': categoryId,
        'monthlyLimit': monthlyLimit,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory CategoryBudget.fromMap(Map<String, dynamic> map) {
    return CategoryBudget(
      categoryId: map['categoryId'] as String,
      monthlyLimit: (map['monthlyLimit'] as num).toDouble(),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

enum BudgetDisciplineStatus { under, near, over, unset }

class CategoryDiscipline {
  const CategoryDiscipline({
    required this.categoryId,
    required this.spent,
    required this.limit,
  });

  final String categoryId;
  final double spent;

  /// Allocated envelope for the month (from salary plan or template).
  final double? limit;

  double get allocated => limit ?? 0;

  double get remaining => limit == null ? 0 : (limit! - spent);

  double get spare => remaining > 0 ? remaining : 0;

  double get overspend => remaining < 0 ? -remaining : 0;

  double get progress =>
      limit == null || limit! <= 0 ? 0 : (spent / limit!).clamp(0.0, 2.0);

  BudgetDisciplineStatus get status {
    if (limit == null || limit! <= 0) return BudgetDisciplineStatus.unset;
    if (spent > limit!) return BudgetDisciplineStatus.over;
    if (spent >= limit! * 0.8) return BudgetDisciplineStatus.near;
    return BudgetDisciplineStatus.under;
  }

  bool get isOver => status == BudgetDisciplineStatus.over;
}

/// Global buffer fed by unused envelopes; covers category overspend.
class BudgetSavings {
  const BudgetSavings({
    required this.balance,
    required this.updatedAt,
  });

  final double balance;
  final DateTime updatedAt;

  static BudgetSavings empty() => BudgetSavings(
        balance: 0,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );

  BudgetSavings copyWith({double? balance, DateTime? updatedAt}) {
    return BudgetSavings(
      balance: balance ?? this.balance,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'balance': balance,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BudgetSavings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return BudgetSavings.empty();
    return BudgetSavings(
      balance: (map['balance'] as num?)?.toDouble() ?? 0,
      updatedAt: map['updatedAt'] is String
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// One month's salary allocation snapshot.
class BudgetMonth {
  const BudgetMonth({
    required this.monthKey,
    required this.salaryAmount,
    required this.allocations,
    required this.closed,
    required this.updatedAt,
    this.closedAt,
    this.spareToSavings = 0,
    this.overspendFromSavings = 0,
    this.unallocatedToSavings = 0,
  });

  final String monthKey;
  final double salaryAmount;
  final Map<String, double> allocations;
  final bool closed;
  final DateTime updatedAt;
  final DateTime? closedAt;

  /// Unused category envelopes moved into savings on close.
  final double spareToSavings;

  /// Overspend covered by savings on close.
  final double overspendFromSavings;

  /// Salary not assigned to any category, moved to savings on allocate.
  final double unallocatedToSavings;

  double get totalAllocated =>
      allocations.values.fold(0.0, (sum, v) => sum + v);

  BudgetMonth copyWith({
    double? salaryAmount,
    Map<String, double>? allocations,
    bool? closed,
    DateTime? updatedAt,
    DateTime? closedAt,
    double? spareToSavings,
    double? overspendFromSavings,
    double? unallocatedToSavings,
    bool clearClosedAt = false,
  }) {
    return BudgetMonth(
      monthKey: monthKey,
      salaryAmount: salaryAmount ?? this.salaryAmount,
      allocations: allocations ?? this.allocations,
      closed: closed ?? this.closed,
      updatedAt: updatedAt ?? this.updatedAt,
      closedAt: clearClosedAt ? null : (closedAt ?? this.closedAt),
      spareToSavings: spareToSavings ?? this.spareToSavings,
      overspendFromSavings:
          overspendFromSavings ?? this.overspendFromSavings,
      unallocatedToSavings:
          unallocatedToSavings ?? this.unallocatedToSavings,
    );
  }

  Map<String, dynamic> toMap() => {
        'monthKey': monthKey,
        'salaryAmount': salaryAmount,
        'allocations': allocations,
        'closed': closed,
        'updatedAt': updatedAt.toIso8601String(),
        if (closedAt != null) 'closedAt': closedAt!.toIso8601String(),
        'spareToSavings': spareToSavings,
        'overspendFromSavings': overspendFromSavings,
        'unallocatedToSavings': unallocatedToSavings,
      };

  factory BudgetMonth.fromMap(Map<String, dynamic> map) {
    final raw = map['allocations'];
    final allocations = <String, double>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is num) allocations[key.toString()] = value.toDouble();
      });
    }
    return BudgetMonth(
      monthKey: map['monthKey'] as String? ?? '',
      salaryAmount: (map['salaryAmount'] as num?)?.toDouble() ?? 0,
      allocations: allocations,
      closed: map['closed'] as bool? ?? false,
      updatedAt: map['updatedAt'] is String
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
      closedAt: map['closedAt'] is String
          ? DateTime.parse(map['closedAt'] as String)
          : null,
      spareToSavings: (map['spareToSavings'] as num?)?.toDouble() ?? 0,
      overspendFromSavings:
          (map['overspendFromSavings'] as num?)?.toDouble() ?? 0,
      unallocatedToSavings:
          (map['unallocatedToSavings'] as num?)?.toDouble() ?? 0,
    );
  }
}

class MonthBudgetSettlement {
  const MonthBudgetSettlement({
    required this.spare,
    required this.overspend,
    required this.coveredFromSavings,
    required this.savingsAfter,
  });

  final double spare;
  final double overspend;
  final double coveredFromSavings;
  final double savingsAfter;
}

/// Live month envelope view for UI.
class MonthBudgetView {
  const MonthBudgetView({
    required this.monthKey,
    required this.period,
    required this.savings,
    required this.categories,
    required this.projectedSpare,
    required this.projectedOverspend,
    required this.projectedCoveredFromSavings,
    required this.projectedUncoveredOverspend,
    required this.savingsIfSettledNow,
  });

  final String monthKey;
  final BudgetMonth? period;
  final BudgetSavings savings;
  final List<CategoryDiscipline> categories;
  final double projectedSpare;
  final double projectedOverspend;
  final double projectedCoveredFromSavings;
  final double projectedUncoveredOverspend;
  final double savingsIfSettledNow;

  bool get hasAllocation =>
      period != null && (period!.salaryAmount > 0 || period!.allocations.isNotEmpty);

  bool get isClosed => period?.closed ?? false;

  double get salary => period?.salaryAmount ?? 0;

  double get totalAllocated =>
      categories.fold(0.0, (s, c) => s + (c.limit ?? 0));

  double get totalSpent => categories.fold(0.0, (s, c) => s + c.spent);

  /// Salary not yet put into a category (still this month, not savings).
  double get unassignedSalary {
    final left = salary - totalAllocated;
    return left > 0 ? left : 0;
  }

  /// Unused envelopes this month (becomes savings only after month ends).
  double get leftoverThisMonth => projectedSpare;

  /// Actual savings buffer carried from settled past months.
  double get carriedSavings => savings.balance;

  /// Savings still free after covering current overspend.
  double get freeSavings {
    final used = projectedCoveredFromSavings;
    final left = savings.balance - used;
    return left < 0 ? 0 : left;
  }

  int get overCount =>
      categories.where((c) => c.status == BudgetDisciplineStatus.over).length;

  int get trackedCount => categories
      .where((c) => c.status != BudgetDisciplineStatus.unset)
      .length;
}

String budgetMonthKey(DateTime month) {
  final y = month.year.toString().padLeft(4, '0');
  final m = month.month.toString().padLeft(2, '0');
  return '$y-$m';
}

DateTime budgetMonthFromKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]));
}

DateTime previousBudgetMonth(DateTime month) =>
    DateTime(month.year, month.month - 1);

MonthBudgetSettlement settleBudgetMonth({
  required Map<String, double> allocations,
  required Map<String, double> spentByCategory,
  required double savingsBalance,
  double salaryAmount = 0,
}) {
  var spare = 0.0;
  var overspend = 0.0;
  for (final entry in allocations.entries) {
    final spent = spentByCategory[entry.key] ?? 0;
    final delta = entry.value - spent;
    if (delta > 0) {
      spare += delta;
    } else {
      overspend += -delta;
    }
  }

  // Salary not assigned to any category also becomes savings when the month settles.
  final allocatedTotal = allocations.values.fold(0.0, (s, v) => s + v);
  final unassigned = salaryAmount - allocatedTotal;
  if (unassigned > 0) spare += unassigned;

  final afterSpare = savingsBalance + spare;
  final covered = overspend < afterSpare ? overspend : afterSpare;
  return MonthBudgetSettlement(
    spare: spare,
    overspend: overspend,
    coveredFromSavings: covered,
    savingsAfter: afterSpare - covered,
  );
}
