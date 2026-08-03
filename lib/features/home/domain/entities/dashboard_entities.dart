import 'package:mysphere/features/goals/domain/entities/sinking_fund_contribution.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

export 'package:mysphere/features/goals/domain/entities/sinking_fund_contribution.dart';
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
    this.contributions = const [],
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
  final List<SinkingFundContribution> contributions;

  double get progress =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0;

  double monthlyRequired(DateTime from) {
    final months = _monthsBetween(from, targetDate);
    if (months <= 0) return remaining;
    return remaining / months;
  }

  double get remaining => (targetAmount - savedAmount).clamp(0, targetAmount);

  double contributedInMonth(DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return contributions
        .where((c) => !c.date.isBefore(start) && c.date.isBefore(end))
        .fold(0.0, (sum, c) => sum + c.amount);
  }

  /// Keeps [savedAmount] aligned with contribution history.
  static SinkingFund withSyncedTotals(SinkingFund fund) {
    if (fund.contributions.isEmpty) return fund;
    final total = fund.contributions.fold(0.0, (sum, c) => sum + c.amount);
    return fund.copyWith(savedAmount: total.clamp(0, fund.targetAmount));
  }

  SinkingFund copyWith({
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? targetDate,
    String? description,
    String? iconName,
    List<SinkingFundContribution>? contributions,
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
      contributions: contributions ?? this.contributions,
    );
  }

  int _monthsBetween(DateTime from, DateTime to) {
    return (to.year - from.year) * 12 + to.month - from.month;
  }
}

/// Month cashflow snapshot used by Home + Analytics.
///
/// Available = (salary + received + other income) − spend − card bills
/// − given − debt − invest − goals.
class DashboardSummary {
  const DashboardSummary({
    required this.totalIncome,
    required this.salaryIncome,
    required this.lentReceivedThisMonth,
    required this.totalExpense,
    required this.cardBillsPaidThisMonth,
    required this.investmentOutflow,
    required this.debtPaidThisMonth,
    required this.debtDueThisMonth,
    required this.sinkingOutflow,
    required this.lentOutThisMonth,
    required this.recentTransactions,
    required this.categoryBreakdown,
    required this.totalLentOwed,
    required this.totalBorrowedOwed,
    required this.sinkingFunds,
    required this.investments,
  });

  static const empty = DashboardSummary(
    totalIncome: 0,
    salaryIncome: 0,
    lentReceivedThisMonth: 0,
    totalExpense: 0,
    cardBillsPaidThisMonth: 0,
    investmentOutflow: 0,
    debtPaidThisMonth: 0,
    debtDueThisMonth: 0,
    sinkingOutflow: 0,
    lentOutThisMonth: 0,
    recentTransactions: [],
    categoryBreakdown: {},
    totalLentOwed: 0,
    totalBorrowedOwed: 0,
    sinkingFunds: [],
    investments: [],
  );

  /// All income including salary, lend recoveries, and other.
  final double totalIncome;
  final double salaryIncome;

  /// Money received back from people who owe you (lent EMI / repay).
  final double lentReceivedThisMonth;

  final double totalExpense;
  final double cardBillsPaidThisMonth;
  final double investmentOutflow;
  final double debtPaidThisMonth;
  final double debtDueThisMonth;
  final double sinkingOutflow;
  final double lentOutThisMonth;

  final List<Transaction> recentTransactions;
  final Map<String, double> categoryBreakdown;
  final double totalLentOwed;
  final double totalBorrowedOwed;
  final List<SinkingFund> sinkingFunds;
  final List<Investment> investments;

  double get otherIncome =>
      (totalIncome - salaryIncome - lentReceivedThisMonth)
          .clamp(0.0, double.infinity);

  double get totalOutflow =>
      totalExpense +
      cardBillsPaidThisMonth +
      lentOutThisMonth +
      debtPaidThisMonth +
      investmentOutflow +
      sinkingOutflow;

  double get available => totalIncome - totalOutflow;

  double get totalBalance => available;

  double get disciplineRate =>
      totalIncome > 0 ? (available / totalIncome).clamp(-1.0, 1.0) : 0;

  double get totalPortfolioValue =>
      investments.fold(0.0, (sum, i) => sum + i.currentValue);

  double get totalPortfolioInvested =>
      investments.fold(0.0, (sum, i) => sum + i.investedAmount);
}
