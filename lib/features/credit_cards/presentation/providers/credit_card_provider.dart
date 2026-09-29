import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/core/utils/async_loading.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/domain/statement_emi_settlement.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:uuid/uuid.dart';

final creditCardsProvider = StreamProvider<List<CreditCard>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(creditCardRepositoryProvider).watchCards();
});

final creditLimitGroupsProvider = StreamProvider<List<CreditLimitGroup>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(creditCardRepositoryProvider).watchGroups();
});

final creditCardsOverviewProvider = Provider<AsyncValue<CreditCardsOverview>>((
  ref,
) {
  final cards = ref.watch(creditCardsProvider);
  final groups = ref.watch(creditLimitGroupsProvider);
  if (isInitialAsyncLoading(cards) || isInitialAsyncLoading(groups)) {
    return const AsyncValue.loading();
  }
  if (cards.hasError) {
    return AsyncValue.error(cards.error!, cards.stackTrace!);
  }
  if (groups.hasError) {
    return AsyncValue.error(groups.error!, groups.stackTrace!);
  }
  final cardList = cards.value ?? [];
  final groupList = groups.value ?? [];
  return AsyncValue.data(
    CreditCardsOverview(
      cards: cardList,
      groups: groupList,
      views: buildCreditCardViews(cards: cardList, groups: groupList),
    ),
  );
});

/// List keeps the grouped wallet. Stack is the deck. Session only, so the
/// next launch still opens on the list.
enum CreditCardListMode { list, stack }

final creditCardListModeProvider = StateProvider<CreditCardListMode>(
  (ref) => CreditCardListMode.list,
);

final creditCardActivitiesProvider =
    StreamProvider.family<List<CreditCardActivity>, String?>((ref, cardId) {
      final user = ref.watch(authStateProvider).valueOrNull;
      if (user == null) return Stream.value(const []);
      return ref
          .watch(creditCardRepositoryProvider)
          .watchActivities(cardId: cardId);
    });

class CreditCardController {
  CreditCardController(this._ref);
  final Ref _ref;
  static const _uuid = Uuid();

  /// Shared-limit flow:
  /// - Off → individual limit only.
  /// - On + no partner → mark [isShareable] until another card maps in.
  /// - On + partner → join/create a pool; each card keeps its own usage/pay.
  Future<String?> saveCard({
    CreditCard? existing,
    required String bankName,
    required CreditCardNetwork network,
    required String lastSixDigits,
    required double creditLimit,
    required int statementDay,
    required int dueDay,
    String? nickname,
    double? outstandingBalance,
    double? statementDueAmount,
    String? note,
    int? colorHex,
    bool enableSharedLimit = false,

    /// Other card to map into the same shared pool (null = wait for partner).
    String? linkToCardId,

    /// Pool cap when creating a new shared group.
    double? sharedPoolLimit,
  }) async {
    final digits = lastSixDigits.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4 || digits.length > 6) {
      return 'Enter last 4–6 digits of the card.';
    }
    if (bankName.trim().isEmpty) return 'Bank name is required.';
    if (creditLimit < 0) return 'Limit cannot be negative.';
    if (statementDay < 1 || statementDay > 28) {
      return 'Statement day must be 1–28.';
    }
    if (dueDay < 1 || dueDay > 28) return 'Due day must be 1–28.';

    final repo = _ref.read(creditCardRepositoryProvider);
    final cardsResult = await repo.getCards();
    final allCards = cardsResult.fold<List<CreditCard>?>((_) => null, (r) => r);
    if (allCards == null) {
      return cardsResult.fold((l) => l.message, (_) => null);
    }

    final now = DateTime.now();
    final cardId = existing?.uuid ?? _uuid.v4();
    final due = statementDueAmount ?? existing?.statementDueAmount ?? 0;
    final outstanding = outstandingBalance ?? existing?.outstandingBalance ?? 0;

    String? groupId;
    var isShareable = false;
    final previousGroupId = existing?.limitGroupId;

    if (enableSharedLimit) {
      isShareable = true;
      final partnerId = linkToCardId?.trim();
      if (partnerId != null && partnerId.isNotEmpty) {
        if (partnerId == cardId) {
          return 'Pick a different card to share the limit with.';
        }
        CreditCard? partner;
        for (final c in allCards) {
          if (c.uuid == partnerId) {
            partner = c;
            break;
          }
        }
        if (partner == null) return 'Card to link was not found.';

        if (partner.hasSharedLimit) {
          groupId = partner.limitGroupId;
          final pool = sharedPoolLimit;
          if (pool != null && pool > 0 && groupId != null) {
            final groups = await _ref.read(creditLimitGroupsProvider.future);
            CreditLimitGroup? g;
            for (final item in groups) {
              if (item.uuid == groupId) {
                g = item;
                break;
              }
            }
            if (g != null && g.sharedLimit != pool) {
              final upd = await repo.upsertGroup(
                g.copyWith(sharedLimit: pool, updatedAt: now),
              );
              if (upd.isLeft()) {
                return upd.fold((l) => l.message, (_) => null);
              }
            }
          }
          if (!partner.isShareable) {
            final pResult = await repo.upsertCard(
              partner.copyWith(isShareable: true, updatedAt: now),
            );
            if (pResult.isLeft()) {
              return pResult.fold((l) => l.message, (_) => null);
            }
          }
        } else {
          final poolLimit = sharedPoolLimit != null && sharedPoolLimit > 0
              ? sharedPoolLimit
              : (creditLimit > partner.creditLimit
                    ? creditLimit
                    : partner.creditLimit);
          if (poolLimit <= 0) {
            return 'Shared pool limit must be greater than zero.';
          }
          final group = CreditLimitGroup(
            uuid: _uuid.v4(),
            name: _sharedPoolName(bankName, partner.bankName),
            sharedLimit: poolLimit,
            updatedAt: now,
          );
          final gResult = await repo.upsertGroup(group);
          if (gResult.isLeft()) {
            return gResult.fold((l) => l.message, (_) => null);
          }
          groupId = group.uuid;
          final pResult = await repo.upsertCard(
            partner.copyWith(
              limitGroupId: groupId,
              isShareable: true,
              updatedAt: now,
            ),
          );
          if (pResult.isLeft()) {
            return pResult.fold((l) => l.message, (_) => null);
          }
        }
      }
      // No partner → shareable + no group until another card maps in.
    }

    final card = CreditCard(
      uuid: cardId,
      bankName: bankName.trim(),
      network: network,
      lastSixDigits: digits.length > 6
          ? digits.substring(digits.length - 6)
          : digits,
      nickname: nickname?.trim().isEmpty == true ? null : nickname?.trim(),
      creditLimit: creditLimit,
      limitGroupId: groupId,
      isShareable: isShareable,
      statementDay: statementDay,
      dueDay: dueDay,
      outstandingBalance: outstanding,
      statementDueAmount: due,
      lastStatementTotal: existing == null
          ? due
          : (due > existing.lastStatementTotal
                ? due
                : existing.lastStatementTotal),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      colorHex: colorHex ?? existing?.colorHex ?? _bankColor(bankName),
      updatedAt: now,
      createdAt: existing?.createdAt ?? now,
    );

    final result = await repo.upsertCard(card);
    if (result.isLeft()) {
      return result.fold((l) => l.message, (_) => null);
    }

    // Left a previous shared pool — clean up lonely siblings / empty groups.
    if (previousGroupId != null &&
        previousGroupId.isNotEmpty &&
        previousGroupId != groupId) {
      await _cleanupSharedGroup(previousGroupId, excludeCardId: cardId);
    }

    return null;
  }

  String _sharedPoolName(String a, String b) {
    final left = a.trim();
    final right = b.trim();
    if (left.toLowerCase() == right.toLowerCase()) {
      return '$left shared limit';
    }
    return '$left + $right shared';
  }

  Future<void> _cleanupSharedGroup(
    String groupId, {
    required String excludeCardId,
  }) async {
    final repo = _ref.read(creditCardRepositoryProvider);
    final cardsResult = await repo.getCards();
    final cards = cardsResult.fold<List<CreditCard>?>((_) => null, (r) => r);
    if (cards == null) return;

    final remaining = cards
        .where((c) => c.limitGroupId == groupId && c.uuid != excludeCardId)
        .toList();
    final now = DateTime.now();
    if (remaining.isEmpty) {
      await repo.deleteGroup(groupId);
      return;
    }
    if (remaining.length == 1) {
      final alone = remaining.first;
      await repo.upsertCard(
        alone.copyWith(
          clearLimitGroup: true,
          isShareable: true,
          updatedAt: now,
        ),
      );
      await repo.deleteGroup(groupId);
    }
  }

  Future<String?> deleteCard(String uuid) async {
    final cards = await _ref.read(creditCardRepositoryProvider).getCards();
    final list = cards.fold<List<CreditCard>?>((_) => null, (r) => r);
    String? groupId;
    for (final c in list ?? const <CreditCard>[]) {
      if (c.uuid == uuid) {
        groupId = c.limitGroupId;
        break;
      }
    }
    final result = await _ref
        .read(creditCardRepositoryProvider)
        .deleteCard(uuid);
    if (result.isLeft()) {
      return result.fold((l) => l.message, (_) => null);
    }
    if (groupId != null && groupId.isNotEmpty) {
      await _cleanupSharedGroup(groupId, excludeCardId: uuid);
    }
    return null;
  }

  Future<String?> updateDueAmount(String cardId, double amount) async {
    if (amount < 0) return 'Due amount cannot be negative.';
    final cards = await _ref.read(creditCardRepositoryProvider).getCards();
    final list = cards.fold<List<CreditCard>?>((l) => null, (r) => r);
    CreditCard? card;
    for (final c in list ?? const <CreditCard>[]) {
      if (c.uuid == cardId) {
        card = c;
        break;
      }
    }
    if (card == null) return 'Card not found.';
    final result = await _ref
        .read(creditCardRepositoryProvider)
        .upsertCard(
          card.copyWith(
            statementDueAmount: amount,
            lastStatementTotal: amount > 0 ? amount : card.lastStatementTotal,
            updatedAt: DateTime.now(),
          ),
        );
    return result.fold((l) => l.message, (_) => null);
  }

  /// Set live outstanding without logging activity (correction / sync from bank).
  Future<String?> updateOutstanding(String cardId, double amount) async {
    if (amount < 0) return 'Outstanding cannot be negative.';
    final cards = await _ref.read(creditCardRepositoryProvider).getCards();
    final list = cards.fold<List<CreditCard>?>((l) => null, (r) => r);
    CreditCard? card;
    for (final c in list ?? const <CreditCard>[]) {
      if (c.uuid == cardId) {
        card = c;
        break;
      }
    }
    if (card == null) return 'Card not found.';
    final result = await _ref
        .read(creditCardRepositoryProvider)
        .upsertCard(
          card.copyWith(outstandingBalance: amount, updatedAt: DateTime.now()),
        );
    return result.fold((l) => l.message, (_) => null);
  }

  Future<String?> recordActivity({
    required String cardId,
    required CreditCardActivityType type,
    required double amount,
    required DateTime date,
    required String title,
    double feeAmount = 0,
    String? note,
    bool logAgainstSalary = true,
    PaymentMethod salaryPaymentMethod = PaymentMethod.upi,
    String salaryCategoryId = 'bills',
    String? existingTransactionUuid,
    String? linkedLendRecordId,
    bool affectsStatementDue = true,
    bool enforceLimit = true,
  }) async {
    if (amount <= 0 && type != CreditCardActivityType.adjustment) {
      return 'Enter a valid amount.';
    }
    if (title.trim().isEmpty) return 'Add a short title.';
    if (feeAmount < 0) return 'Fee cannot be negative.';

    String? linkedTxnId = existingTransactionUuid;
    StatementEmiSettlement? statementSettlement;
    List<LendRecord> statementRecords = const [];

    final settlesStatement =
        type == CreditCardActivityType.payment && affectsStatementDue;
    if (settlesStatement) {
      final prepared = await _prepareStatementSettlement(
        cardId: cardId,
        paidOn: date,
        paymentAmount: amount,
      );
      statementSettlement = prepared?.settlement;
      statementRecords = prepared?.records ?? const [];
    }

    final salaryAmount = settlesStatement
        ? (logAgainstSalary
              ? (statementSettlement?.salaryAmount ?? amount)
              : 0.0)
        : (logAgainstSalary ? amount : 0.0);

    if (type == CreditCardActivityType.payment &&
        salaryAmount > 0.005 &&
        linkedTxnId == null) {
      linkedTxnId = _uuid.v4();
      final method = salaryPaymentMethod == PaymentMethod.card
          ? PaymentMethod.upi
          : salaryPaymentMethod;
      final txn = Transaction(
        uuid: linkedTxnId,
        title: title.trim(),
        amount: salaryAmount,
        type: TransactionType.expense,
        categoryId: salaryCategoryId,
        date: date,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
        paymentMethod: method,
      );
      final txnResult = await _ref.read(transactionRepositoryProvider).add(txn);
      if (txnResult.isLeft()) {
        return txnResult.fold((l) => l.message, (_) => null);
      }
    }

    final activity = CreditCardActivity(
      uuid: _uuid.v4(),
      cardId: cardId,
      type: type,
      amount: amount,
      feeAmount: feeAmount,
      title: title.trim(),
      date: date,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      linkedTransactionUuid: linkedTxnId,
      linkedLendRecordId: linkedLendRecordId,
      affectsStatementDue:
          type == CreditCardActivityType.payment && affectsStatementDue,
      userSpendAmount: settlesStatement
          ? (statementSettlement?.salaryAmount ?? amount)
          : null,
      createdAt: DateTime.now(),
    );

    if (enforceLimit && activity.outstandingDelta > 0) {
      final over = await _sharedLimitExceeded(
        cardId: cardId,
        extraOutstanding: activity.outstandingDelta,
      );
      if (over != null) {
        if (linkedTxnId != null && existingTransactionUuid == null) {
          await _ref.read(transactionRepositoryProvider).delete(linkedTxnId);
        }
        return over;
      }
    }

    final result = await _ref
        .read(creditCardRepositoryProvider)
        .addActivity(activity);
    if (result.isLeft() &&
        linkedTxnId != null &&
        existingTransactionUuid == null) {
      await _ref.read(transactionRepositoryProvider).delete(linkedTxnId);
    }
    if (result.isRight() && statementSettlement != null) {
      await _markStatementEmisPaid(
        records: statementRecords,
        settlement: statementSettlement,
        paidOn: date,
      );
    }
    return result.fold((l) => l.message, (_) => null);
  }

  Future<({StatementEmiSettlement settlement, List<LendRecord> records})?>
  _prepareStatementSettlement({
    required String cardId,
    required DateTime paidOn,
    required double paymentAmount,
  }) async {
    final cards = await _ref.read(creditCardRepositoryProvider).getCards();
    final cardList = cards.fold<List<CreditCard>?>((_) => null, (rows) => rows);
    CreditCard? card;
    for (final candidate in cardList ?? const <CreditCard>[]) {
      if (candidate.uuid == cardId) {
        card = candidate;
        break;
      }
    }
    if (card == null) return null;

    final lendResult = await _ref.read(lendRepositoryProvider).getAll();
    final records = lendResult.fold<List<LendRecord>?>(
      (_) => null,
      (rows) => rows,
    );
    if (records == null) return null;

    final settlement = settleStatementEmis(
      statementDay: card.statementDay,
      dueDay: card.dueDay,
      paidOn: paidOn,
      paymentAmount: paymentAmount,
      installments: cardStatementEmiSlices(cardId: cardId, records: records),
    );
    return (settlement: settlement, records: records);
  }

  Future<void> _markStatementEmisPaid({
    required List<LendRecord> records,
    required StatementEmiSettlement settlement,
    required DateTime paidOn,
  }) async {
    final changed = markCardEmisSettledByStatement(
      records: records,
      settlement: settlement,
      paidOn: paidOn,
    );
    final repo = _ref.read(lendRepositoryProvider);
    for (final record in changed) {
      await repo.update(record);
    }
  }

  Future<String?> _sharedLimitExceeded({
    required String cardId,
    required double extraOutstanding,
  }) async {
    final overview = _ref.read(creditCardsOverviewProvider).valueOrNull;
    if (overview == null) return null;
    CreditCardView? view;
    for (final v in overview.views) {
      if (v.card.uuid == cardId) {
        view = v;
        break;
      }
    }
    if (view == null) return null;
    final nextUsed = view.groupOutstanding + extraOutstanding;
    if (nextUsed > view.effectiveLimit + 0.009) {
      if (view.isShared || view.card.hasSharedLimit) {
        return 'Shared limit exceeded. Available: '
            '${view.available.toStringAsFixed(0)}.';
      }
      return 'Limit exceeded. Available: ${view.available.toStringAsFixed(0)}.';
    }
    return null;
  }

  Future<String?> deleteActivity(String uuid) async {
    final acts = await _ref
        .read(creditCardRepositoryProvider)
        .watchActivities()
        .first;
    CreditCardActivity? activity;
    for (final a in acts) {
      if (a.uuid == uuid) {
        activity = a;
        break;
      }
    }
    final result = await _ref
        .read(creditCardRepositoryProvider)
        .deleteActivity(uuid);
    if (result.isLeft()) {
      return result.fold((l) => l.message, (_) => null);
    }
    final linked = activity?.linkedTransactionUuid;
    if (linked != null && linked.isNotEmpty) {
      await _ref.read(transactionRepositoryProvider).delete(linked);
    }
    return null;
  }

  /// Attach a swipe to a lend record without changing outstanding.
  Future<String?> linkActivityToLend({
    required String activityUuid,
    required String lendRecordId,
    String? title,
    String? note,
  }) async {
    final acts = await _ref
        .read(creditCardRepositoryProvider)
        .watchActivities()
        .first;
    CreditCardActivity? activity;
    for (final a in acts) {
      if (a.uuid == activityUuid) {
        activity = a;
        break;
      }
    }
    if (activity == null) return 'Activity not found.';
    final updated = activity.copyWith(
      linkedLendRecordId: lendRecordId,
      title: title,
      note: note,
    );
    final result = await _ref
        .read(creditCardRepositoryProvider)
        .updateActivity(updated);
    return result.fold((l) => l.message, (_) => null);
  }

  int _bankColor(String bank) {
    final key = bank.toLowerCase();
    if (key.contains('sbi')) return 0xFF1E3A8A;
    if (key.contains('hdfc')) return 0xFF004C8F;
    if (key.contains('axis')) return 0xFF97144D;
    if (key.contains('icici')) return 0xFFF58220;
    if (key.contains('kotak')) return 0xFFED1C24;
    if (key.contains('yes')) return 0xFF002B5C;
    if (key.contains('amex')) return 0xFF006FCF;
    return 0xFF0F766E;
  }
}

final creditCardControllerProvider = Provider<CreditCardController>((ref) {
  return CreditCardController(ref);
});
