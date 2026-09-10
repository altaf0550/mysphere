import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:uuid/uuid.dart';

final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchAll();
});

final transactionFilterProvider = StateProvider<TransactionType?>(
  (ref) => null,
);

final filteredTransactionsProvider = Provider<AsyncValue<List<Transaction>>>((
  ref,
) {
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
    String? creditCardId,
    String? lendRecordId,
  }) async {
    if (amount <= 0 || title.trim().isEmpty) return false;
    if (paymentMethod == PaymentMethod.card &&
        (creditCardId == null || creditCardId.isEmpty)) {
      return false;
    }

    final txnId = const Uuid().v4();
    final txn = Transaction(
      uuid: txnId,
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      paymentMethod: paymentMethod,
      creditCardId: paymentMethod == PaymentMethod.card ? creditCardId : null,
      lendRecordId: lendRecordId,
    );
    final result = await ref.read(transactionRepositoryProvider).add(txn);
    if (result.isLeft()) return false;

    if (type == TransactionType.expense &&
        paymentMethod == PaymentMethod.card &&
        creditCardId != null) {
      final err = await ref
          .read(creditCardControllerProvider)
          .recordActivity(
            cardId: creditCardId,
            type: CreditCardActivityType.purchase,
            amount: amount,
            title: title.trim(),
            date: date,
            note: note,
            logAgainstSalary: false,
            existingTransactionUuid: txnId,
          );
      if (err != null) {
        await ref.read(transactionRepositoryProvider).delete(txnId);
        return false;
      }
    }

    return true;
  }

  Future<bool> saveTransaction(Transaction transaction) async {
    if (transaction.amount <= 0 || transaction.title.trim().isEmpty) {
      return false;
    }
    if (transaction.paymentMethod == PaymentMethod.card &&
        (transaction.creditCardId == null ||
            transaction.creditCardId!.isEmpty)) {
      return false;
    }
    final result = await ref
        .read(transactionRepositoryProvider)
        .update(transaction);
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final acts = await ref
        .read(creditCardRepositoryProvider)
        .watchActivities()
        .first;
    for (final a in acts) {
      if (a.linkedTransactionUuid == uuid) {
        await ref.read(creditCardRepositoryProvider).deleteActivity(a.uuid);
      }
    }
    final result = await ref.read(transactionRepositoryProvider).delete(uuid);
    return result.isRight();
  }
}

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
      TransactionController.new,
    );
