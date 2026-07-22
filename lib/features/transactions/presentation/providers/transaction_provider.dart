import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:uuid/uuid.dart';

final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchAll();
});

final transactionFilterProvider = StateProvider<TransactionType?>((ref) => null);

final filteredTransactionsProvider = Provider<AsyncValue<List<Transaction>>>((ref) {
  final filter = ref.watch(transactionFilterProvider);
  final txns = ref.watch(transactionsProvider);
  return txns.whenData((list) {
    if (filter == null) return list;
    return list.where((t) => t.type == filter).toList();
  });
});

class TransactionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> add({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String? note,
    PaymentMethod paymentMethod = PaymentMethod.cash,
  }) async {
    if (amount <= 0 || title.trim().isEmpty) return false;
    final repo = ref.read(transactionRepositoryProvider);
    final txn = Transaction(
      uuid: const Uuid().v4(),
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      paymentMethod: paymentMethod,
    );
    final result = await repo.add(txn);
    return result.isRight();
  }

  Future<bool> saveTransaction(Transaction transaction) async {
    if (transaction.amount <= 0 || transaction.title.trim().isEmpty) {
      return false;
    }
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.update(transaction);
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.delete(uuid);
    return result.isRight();
  }
}

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
  TransactionController.new,
);
