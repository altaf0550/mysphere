class CategoryBudget {
  const CategoryBudget({
    required this.categoryId,
    required this.monthlyLimit,
    required this.updatedAt,
  });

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
  final double? limit;

  double get remaining =>
      limit == null ? 0 : (limit! - spent);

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
