import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:uuid/uuid.dart';

final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchAll();
});

final transactionFilterProvider = StateProvider<TransactionType?>(
  (ref) => null,
);

bool isSameCalendarMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

/// Distinct year-months that have at least one record, plus the current month.
List<DateTime> recordMonthsFrom(List<Transaction> list, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final map = <String, DateTime>{
    '${today.year}-${today.month}': DateTime(today.year, today.month),
  };
  for (final t in list) {
    map.putIfAbsent(
      '${t.date.year}-${t.date.month}',
      () => DateTime(t.date.year, t.date.month),
    );
  }
  final months = map.values.toList()..sort((a, b) => a.compareTo(b));
  return months;
}

final recordMonthsProvider = Provider<AsyncValue<List<DateTime>>>((ref) {
  return ref.watch(transactionsProvider).whenData(recordMonthsFrom);
});

final filteredTransactionsProvider = Provider<AsyncValue<List<Transaction>>>((
  ref,
) {
  final filter = ref.watch(transactionFilterProvider);
  final month = ref.watch(selectedMonthProvider);
  final txns = ref.watch(transactionsProvider);
  return txns.whenData((list) {
    return list.where((t) {
      if (!isSameCalendarMonth(t.date, month)) return false;
      if (filter != null && t.type != filter) return false;
      return true;
    }).toList();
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
    SpendFrom spendFrom = SpendFrom.salary,
    String? savingsHoldingId,
    String? recurringTemplateId,
  }) async {
    if (amount <= 0 || title.trim().isEmpty) return false;
    if (paymentMethod == PaymentMethod.card &&
        (creditCardId == null || creditCardId.isEmpty)) {
      return false;
    }
    final fundedFrom = paymentMethod == PaymentMethod.card
        ? SpendFrom.salary
        : spendFrom;
    if (type == TransactionType.expense &&
        fundedFrom == SpendFrom.savings &&
        (savingsHoldingId == null || savingsHoldingId.isEmpty)) {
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
      spendFrom: type == TransactionType.expense
          ? fundedFrom
          : SpendFrom.salary,
      savingsHoldingId:
          type == TransactionType.expense && fundedFrom == SpendFrom.savings
          ? savingsHoldingId
          : null,
      recurringTemplateId: recurringTemplateId?.trim().isEmpty == true
          ? null
          : recurringTemplateId?.trim(),
    );
    final result = await ref.read(transactionRepositoryProvider).add(txn);
    if (result.isLeft()) return false;
    if (!await _applySavingsFunding(txn)) {
      await ref.read(transactionRepositoryProvider).delete(txnId);
      return false;
    }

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
    final repo = ref.read(transactionRepositoryProvider);
    final existing = await _findTransaction(transaction.uuid);
    if (existing != null) {
      await _reverseSavingsFunding(existing);
    }
    final result = await repo.update(transaction);
    if (result.isLeft()) {
      if (existing != null) await _applySavingsFunding(existing);
      return false;
    }
    if (!await _applySavingsFunding(transaction)) {
      await repo.update(existing ?? transaction);
      if (existing != null) await _applySavingsFunding(existing);
      return false;
    }
    return true;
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
    final existing = await _findTransaction(uuid);
    if (existing != null) {
      await _reverseSavingsFunding(existing);
    }
    final result = await ref.read(transactionRepositoryProvider).delete(uuid);
    if (result.isLeft() && existing != null) {
      await _applySavingsFunding(existing);
      return false;
    }
    return result.isRight();
  }

  Future<Transaction?> _findTransaction(String uuid) async {
    final result = await ref.read(transactionRepositoryProvider).getAll();
    return result.fold((_) => null, (list) {
      for (final t in list) {
        if (t.uuid == uuid) return t;
      }
      return null;
    });
  }

  Future<bool> _applySavingsFunding(Transaction txn) async {
    return _moveSavings(txn, SavingsMovement.withdraw);
  }

  Future<bool> _reverseSavingsFunding(Transaction txn) async {
    return _moveSavings(txn, SavingsMovement.deposit);
  }

  Future<bool> _moveSavings(Transaction txn, SavingsMovement kind) async {
    if (txn.type != TransactionType.expense ||
        txn.spendFrom != SpendFrom.savings) {
      return true;
    }
    final holdingId = txn.savingsHoldingId;
    if (holdingId == null || holdingId.isEmpty || txn.amount <= 0) return true;

    final repo = ref.read(investmentRepositoryProvider);
    final result = await repo.getAll();
    final list = result.fold<List<Investment>?>((_) => null, (r) => r);
    if (list == null) return false;

    Investment? holding;
    for (final item in list) {
      if (item.uuid == holdingId && item.isSavings) {
        holding = item;
        break;
      }
    }
    if (holding == null) return false;
    if (kind == SavingsMovement.withdraw &&
        txn.amount > holding.currentValue + 0.001) {
      return false;
    }
    final updated = holding.applySavingsMovement(
      kind: kind,
      amount: txn.amount,
    );
    final saved = await repo.update(updated);
    return saved.isRight();
  }
}

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
      TransactionController.new,
    );
