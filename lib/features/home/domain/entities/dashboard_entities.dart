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

/// Month cashflow snapshot used by Home + Analytics.
///
/// Available = income − spending − investments − debt payments.
class DashboardSummary {
  const DashboardSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.investmentOutflow,
    required this.debtPaidThisMonth,
    required this.debtDueThisMonth,
    required this.recentTransactions,
    required this.categoryBreakdown,
    required this.totalLentOwed,
    required this.totalBorrowedOwed,
    required this.sinkingFunds,
    required this.investments,
  });

  static const empty = DashboardSummary(
    totalIncome: 0,
    totalExpense: 0,
    investmentOutflow: 0,
    debtPaidThisMonth: 0,
    debtDueThisMonth: 0,
    recentTransactions: [],
    categoryBreakdown: {},
    totalLentOwed: 0,
    totalBorrowedOwed: 0,
    sinkingFunds: [],
    investments: [],
  );

  /// Transaction income this month.
  final double totalIncome;

  /// Lifestyle expense transactions this month (by category).
  final double totalExpense;

  /// Money put into investments this month (SIP / new invest).
  final double investmentOutflow;

  /// EMI / finance / borrow repayments paid this month.
  final double debtPaidThisMonth;

  /// Borrowed installments still due in this month.
  final double debtDueThisMonth;

  final List<Transaction> recentTransactions;
  final Map<String, double> categoryBreakdown;
  final double totalLentOwed;
  final double totalBorrowedOwed;
  final List<SinkingFund> sinkingFunds;
  final List<Investment> investments;

  /// All money that left your pocket this month.
  double get totalOutflow =>
      totalExpense + investmentOutflow + debtPaidThisMonth;

  /// What remains after spend, invest, and debt payments.
  double get available => totalIncome - totalOutflow;

  /// Legacy alias used by older widgets — prefer [available].
  double get totalBalance => available;

  double get disciplineRate =>
      totalIncome > 0 ? (available / totalIncome).clamp(-1.0, 1.0) : 0;

  double get totalPortfolioValue =>
      investments.fold(0.0, (sum, i) => sum + i.currentValue);

  double get totalPortfolioInvested =>
      investments.fold(0.0, (sum, i) => sum + i.investedAmount);
}
