import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mysphere/features/budgets/data/repositories/budget_repository_impl.dart';
import 'package:mysphere/features/credit_cards/data/repositories/credit_card_repository_impl.dart';
import 'package:mysphere/features/goals/data/repositories/sinking_fund_repository_impl.dart';
import 'package:mysphere/features/home/data/repositories/dashboard_repository_impl.dart';
import 'package:mysphere/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:mysphere/features/lend/data/repositories/lend_repository_impl.dart';
import 'package:mysphere/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:mysphere/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:mysphere/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:mysphere/features/transactions/domain/repositories/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final lendRepositoryProvider = Provider<LendRepository>((ref) {
  return LendRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final sinkingFundRepositoryProvider = Provider<SinkingFundRepository>((ref) {
  return SinkingFundRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final investmentRepositoryProvider = Provider<InvestmentRepository>((ref) {
  return InvestmentRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final creditCardRepositoryProvider = Provider<CreditCardRepository>((ref) {
  return CreditCardRepositoryImpl(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});
