import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';
import 'package:uuid/uuid.dart';

final recurringTemplatesProvider = StreamProvider<List<RecurringTemplate>>((
  ref,
) {
  return ref.watch(recurringRepositoryProvider).watchAll();
});

final recurringOccurrencesProvider =
    StreamProvider.family<List<RecurringOccurrence>, String>((ref, monthKey) {
      return ref
          .watch(recurringRepositoryProvider)
          .watchOccurrencesForMonth(monthKey);
    });

/// Active monthly items waiting for preview / approve in the selected month.
final pendingRecurringForMonthProvider = Provider<List<RecurringTemplate>>((
  ref,
) {
  final month = ref.watch(selectedMonthProvider);
  final templates = ref.watch(recurringTemplatesProvider).valueOrNull ?? const [];
  final txns = ref.watch(transactionsProvider).valueOrNull ?? const [];
  final occurrences =
      ref.watch(recurringOccurrencesProvider(budgetMonthKey(month))).valueOrNull ??
      const [];
  return pendingTemplatesForMonth(
    templates: templates,
    transactions: txns,
    occurrences: occurrences,
    month: month,
  );
});

class RecurringController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<RecurringTemplate?> saveTemplate({
    String? uuid,
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required int dayOfMonth,
    String? note,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    String? creditCardId,
    SpendFrom spendFrom = SpendFrom.salary,
    String? savingsHoldingId,
    bool active = true,
    DateTime? createdAt,
  }) async {
    if (amount <= 0 || title.trim().isEmpty) return null;
    if (paymentMethod == PaymentMethod.card &&
        (creditCardId == null || creditCardId.isEmpty)) {
      return null;
    }
    final fundedFrom = paymentMethod == PaymentMethod.card
        ? SpendFrom.salary
        : spendFrom;
    if (type == TransactionType.expense &&
        fundedFrom == SpendFrom.savings &&
        (savingsHoldingId == null || savingsHoldingId.isEmpty)) {
      return null;
    }

    final now = DateTime.now();
    final template = RecurringTemplate(
      uuid: uuid ?? const Uuid().v4(),
      title: title.trim(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      dayOfMonth: dayOfMonth.clamp(1, 28),
      active: active,
      createdAt: createdAt ?? now,
      updatedAt: now,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      paymentMethod: paymentMethod,
      creditCardId: paymentMethod == PaymentMethod.card ? creditCardId : null,
      spendFrom: type == TransactionType.expense
          ? fundedFrom
          : SpendFrom.salary,
      savingsHoldingId:
          type == TransactionType.expense && fundedFrom == SpendFrom.savings
          ? savingsHoldingId
          : null,
    );

    final result = await ref
        .read(recurringRepositoryProvider)
        .upsert(template);
    return result.fold((_) => null, (t) => t);
  }

  Future<bool> setActive(RecurringTemplate template, bool active) async {
    final updated = template.copyWith(active: active, updatedAt: DateTime.now());
    final result = await ref
        .read(recurringRepositoryProvider)
        .upsert(updated);
    return result.isRight();
  }

  Future<bool> deleteTemplate(String uuid) async {
    final result = await ref.read(recurringRepositoryProvider).delete(uuid);
    return result.isRight();
  }

  Future<bool> skipForMonth(RecurringTemplate template, DateTime month) async {
    final occurrence = RecurringOccurrence(
      templateId: template.uuid,
      monthKey: budgetMonthKey(month),
      status: RecurringOccurrenceStatus.skipped,
      updatedAt: DateTime.now(),
    );
    final result = await ref
        .read(recurringRepositoryProvider)
        .upsertOccurrence(occurrence);
    return result.isRight();
  }

  /// Approve a template into the actual transaction track for [month].
  Future<bool> approveForMonth(
    RecurringTemplate template,
    DateTime month, {
    double? amountOverride,
  }) async {
    final amount = amountOverride ?? template.amount;
    if (amount <= 0) return false;

    final date = template.dateForMonth(month);
    final ok = await ref
        .read(transactionControllerProvider.notifier)
        .add(
          title: template.title,
          amount: amount,
          type: template.type,
          categoryId: template.categoryId,
          date: date,
          note: template.note,
          paymentMethod: template.paymentMethod,
          creditCardId: template.creditCardId,
          spendFrom: template.spendFrom,
          savingsHoldingId: template.savingsHoldingId,
          recurringTemplateId: template.uuid,
        );
    if (!ok) return false;

    // Persist the decision so a later delete of the txn does not re-prompt.
    await ref
        .read(recurringRepositoryProvider)
        .upsertOccurrence(
          RecurringOccurrence(
            templateId: template.uuid,
            monthKey: budgetMonthKey(month),
            status: RecurringOccurrenceStatus.approved,
            updatedAt: DateTime.now(),
          ),
        );
    return true;
  }

  Future<int> approveAllForMonth(
    List<RecurringTemplate> templates,
    DateTime month,
  ) async {
    var count = 0;
    for (final t in templates) {
      if (await approveForMonth(t, month)) count++;
    }
    return count;
  }
}

final recurringControllerProvider =
    AsyncNotifierProvider<RecurringController, void>(RecurringController.new);
