import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

export 'package:mysphere/features/investments/domain/entities/investment.dart';
export 'package:mysphere/features/lend/domain/entities/lend_record.dart';

class SinkingFund {
  const SinkingFund({
    required this.uuid,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    this.description,
    this.iconName,
    this.id,
  });

  final int? id;
  final String uuid;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime targetDate;
  final String? description;
  final String? iconName;

  double get progress =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0;

  double monthlyRequired(DateTime from) {
    final months = _monthsBetween(from, targetDate);
    if (months <= 0) return remaining;
    return remaining / months;
  }

  double get remaining => (targetAmount - savedAmount).clamp(0, targetAmount);

  SinkingFund copyWith({
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? targetDate,
    String? description,
    String? iconName,
  }) {
    return SinkingFund(
      id: id,
      uuid: uuid,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: targetDate ?? this.targetDate,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
    );
  }

  int _monthsBetween(DateTime from, DateTime to) {
    return (to.year - from.year) * 12 + to.month - from.month;
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.recentTransactions,
    required this.categoryBreakdown,
    required this.totalLentOwed,
    required this.totalBorrowedOwed,
    required this.sinkingFunds,
    required this.investments,
  });

  static const empty = DashboardSummary(
    totalBalance: 0,
    totalIncome: 0,
    totalExpense: 0,
    recentTransactions: [],
    categoryBreakdown: {},
    totalLentOwed: 0,
    totalBorrowedOwed: 0,
    sinkingFunds: [],
    investments: [],
  );

  final double totalBalance;
  final double totalIncome;
  final double totalExpense;
  final List<Transaction> recentTransactions;
  final Map<String, double> categoryBreakdown;
  final double totalLentOwed;
  final double totalBorrowedOwed;
  final List<SinkingFund> sinkingFunds;
  final List<Investment> investments;

  double get totalPortfolioValue =>
      investments.fold(0.0, (sum, i) => sum + i.currentValue);

  double get totalPortfolioInvested =>
      investments.fold(0.0, (sum, i) => sum + i.investedAmount);
}
