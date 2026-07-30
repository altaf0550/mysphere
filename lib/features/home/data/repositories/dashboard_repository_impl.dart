import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:mysphere/features/investments/data/models/investment_model.dart';
import 'package:mysphere/features/lend/data/models/lend_record_model.dart';
import 'package:mysphere/features/transactions/data/models/transaction_model.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

abstract class DashboardRepository {
  Future<Result<DashboardSummary>> getSummary(DateTime month);
  Stream<DashboardSummary> watchSummary(DateTime month);
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl();

  @override
  Future<Result<DashboardSummary>> getSummary(DateTime month) async {
    try {
      return Right(await _buildSummary(month));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<DashboardSummary> watchSummary(DateTime month) async* {
    yield await _buildSummary(month);
    final controller = StreamController<void>.broadcast();

    final subscriptions = [
      HiveBoxes.transactionsBox.watch().listen((_) => controller.add(null)),
      HiveBoxes.lendRecordsBox.watch().listen((_) => controller.add(null)),
      HiveBoxes.sinkingFundsBox.watch().listen((_) => controller.add(null)),
      HiveBoxes.investmentsBox.watch().listen((_) => controller.add(null)),
    ];

    try {
      await for (final _ in controller.stream) {
        yield await _buildSummary(month);
      }
    } finally {
      for (final sub in subscriptions) {
        await sub.cancel();
      }
      await controller.close();
    }
  }

  Future<DashboardSummary> _buildSummary(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);

    final allTxns = HiveBoxes.transactionsBox.values
        .map((m) => _txnFromMap(Map<String, dynamic>.from(m)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final monthTxns = allTxns.where((t) {
      return !t.date.isBefore(start) && t.date.isBefore(end);
    });

    double income = 0;
    double expense = 0;
    final breakdown = <String, double>{};

    for (final t in monthTxns) {
      if (t.type == TransactionType.income) {
        income += t.amount;
      } else if (t.type == TransactionType.expense) {
        expense += t.amount;
        breakdown[t.categoryId] = (breakdown[t.categoryId] ?? 0) + t.amount;
      }
    }

    double lentOwed = 0;
    double borrowedOwed = 0;
    for (final m in HiveBoxes.lendRecordsBox.values) {
      final l = _lendFromMap(Map<String, dynamic>.from(m));
      final remaining = l.totalAmount - l.paidAmount;
      if (l.status != LendStatus.settled) {
        if (l.direction == LendDirection.lent) {
          lentOwed += remaining;
        } else {
          borrowedOwed += remaining;
        }
      }
    }

    final funds = HiveBoxes.sinkingFundsBox.values
        .map((m) => _fundFromMap(Map<String, dynamic>.from(m)))
        .toList();

    final investments = HiveBoxes.investmentsBox.values
        .map((m) => _invFromMap(Map<String, dynamic>.from(m)))
        .toList();

    return DashboardSummary(
      totalBalance: income - expense,
      totalIncome: income,
      totalExpense: expense,
      recentTransactions: allTxns.take(5).toList(),
      categoryBreakdown: breakdown,
      totalLentOwed: lentOwed,
      totalBorrowedOwed: borrowedOwed,
      sinkingFunds: funds,
      investments: investments,
    );
  }

  Transaction _txnFromMap(Map<String, dynamic> m) => Transaction(
        uuid: m['uuid'] as String,
        title: m['title'] as String,
        amount: (m['amount'] as num).toDouble(),
        type: parseTransactionType(m['type'] as String),
        categoryId: m['categoryId'] as String,
        date: DateTime.parse(m['date'] as String),
        note: m['note'] as String?,
        paymentMethod: parsePaymentMethod(
          m['paymentMethod'] as String? ?? PaymentMethod.cash.name,
        ),
      );

  LendRecord _lendFromMap(Map<String, dynamic> m) => LendRecord(
        uuid: m['uuid'] as String,
        personName: m['personName'] as String,
        totalAmount: (m['totalAmount'] as num).toDouble(),
        paidAmount: (m['paidAmount'] as num).toDouble(),
        direction: parseLendDirection(m['direction'] as String),
        status: parseLendStatus(m['status'] as String),
        kind: parseLendRecordKind(m['kind'] as String?),
        itemName: m['itemName'] as String?,
        monthlyEmiAmount: (m['monthlyEmiAmount'] as num?)?.toDouble(),
        totalInstallments: m['totalInstallments'] as int?,
        paidInstallments: m['paidInstallments'] as int? ?? 0,
        date: DateTime.parse(m['date'] as String),
        note: m['note'] as String?,
      );

  SinkingFund _fundFromMap(Map<String, dynamic> m) => SinkingFund(
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        targetAmount: (m['targetAmount'] as num).toDouble(),
        savedAmount: (m['savedAmount'] as num).toDouble(),
        targetDate: DateTime.parse(m['targetDate'] as String),
        description: m['description'] as String?,
        iconName: m['iconName'] as String?,
      );

  Investment _invFromMap(Map<String, dynamic> m) => Investment(
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        type: parseInvestmentType(m['type'] as String),
        plan: parseInvestmentPlan(m['plan'] as String?),
        investedAmount: (m['investedAmount'] as num).toDouble(),
        currentValue: (m['currentValue'] as num).toDouble(),
        lastUpdated: DateTime.parse(m['lastUpdated'] as String),
        investedDate: m['investedDate'] != null
            ? DateTime.parse(m['investedDate'] as String)
            : null,
        sipStartDate: m['sipStartDate'] != null
            ? DateTime.parse(m['sipStartDate'] as String)
            : null,
        currentSipAmount: (m['currentSipAmount'] as num?)?.toDouble(),
      );
}
