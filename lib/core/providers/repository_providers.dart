import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/goals/data/repositories/sinking_fund_repository_impl.dart';
import 'package:mysphere/features/home/data/repositories/dashboard_repository_impl.dart';
import 'package:mysphere/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:mysphere/features/lend/data/repositories/lend_repository_impl.dart';
import 'package:mysphere/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:mysphere/features/transactions/domain/repositories/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl();
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl();
});

final lendRepositoryProvider = Provider<LendRepository>((ref) {
  return LendRepositoryImpl();
});

final sinkingFundRepositoryProvider = Provider<SinkingFundRepository>((ref) {
  return SinkingFundRepositoryImpl();
});

final investmentRepositoryProvider = Provider<InvestmentRepository>((ref) {
  return InvestmentRepositoryImpl();
});
