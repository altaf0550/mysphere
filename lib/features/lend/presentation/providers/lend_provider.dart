import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/lend/domain/entities/emi_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_payment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/link_card_purchase.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/credit_cards/domain/card_linked_lend.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:uuid/uuid.dart';

final lendRecordsProvider = StreamProvider<List<LendRecord>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  final repo = ref.watch(lendRepositoryProvider);
  return Stream.fromFuture(
    user.getIdToken(),
  ).asyncExpand((_) => repo.watchAll());
});

/// Always starts on Pending. Extra filters and search are session-only and
/// reset when Split & Lend is closed.
const defaultLendListFilter = LendListFilter(status: LendStatus.pending);

final lendFilterProvider = StateProvider<LendListFilter>(
  (ref) => defaultLendListFilter,
);

final lendSearchQueryProvider =
    NotifierProvider<LendSearchQueryNotifier, String>(
      LendSearchQueryNotifier.new,
    );

class LendSearchQueryNotifier extends Notifier<String> {
  Timer? _debounce;

  @override
  String build() {
    ref.onDispose(() => _debounce?.cancel());
    return '';
  }

  /// Immediate clear; non-empty queries apply after a short debounce.
  void setQuery(String value) {
    _debounce?.cancel();
    final next = value.trim();
    if (next.isEmpty) {
      state = '';
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 220), () {
      state = next;
    });
  }

  void clear() {
    _debounce?.cancel();
    state = '';
  }
}

bool matchesLendSearch(LendRecord record, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return true;

  final tokens = normalized
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return true;

  final status = switch (record.status) {
    LendStatus.pending => 'pending unpaid',
    LendStatus.partial => 'partial partly paid',
    LendStatus.settled => 'settled paid done',
  };
  final direction = record.isLent
      ? 'lent lend owes you receivable'
      : 'borrowed borrow you owe payable';
  final amounts =
      [
            record.totalAmount,
            record.paidAmount,
            record.remaining,
            if (record.monthlyEmiAmount != null) record.monthlyEmiAmount!,
            if (record.principalAmount != null) record.principalAmount!,
          ]
          .expand((a) sync* {
            yield a.toStringAsFixed(0);
            yield a.toStringAsFixed(2);
          })
          .join(' ');

  final haystack = [
    record.personName,
    record.itemName ?? '',
    record.purposeGroup ?? '',
    record.note ?? '',
    lendKindLabel(record.kind),
    direction,
    status,
    amounts,
  ].join(' ').toLowerCase();

  return tokens.every(haystack.contains);
}

class LendListFilter {
  const LendListFilter({
    this.kind,
    this.direction,
    this.status,
    this.purposeGroup,
    this.overdueOnly = false,
    this.dueThisMonthOnly = false,
    this.linkedToCardOnly = false,
  });

  final LendRecordKind? kind;
  final LendDirection? direction;
  final LendStatus? status;
  final String? purposeGroup;
  final bool overdueOnly;
  final bool dueThisMonthOnly;
  final bool linkedToCardOnly;

  /// Extra filters besides the Pending / Partial / Completed tab.
  bool get isActive =>
      kind != null ||
      direction != null ||
      (purposeGroup != null && purposeGroup!.trim().isNotEmpty) ||
      overdueOnly ||
      dueThisMonthOnly ||
      linkedToCardOnly;

  int get activeCount =>
      (kind != null ? 1 : 0) +
      (direction != null ? 1 : 0) +
      (purposeGroup != null && purposeGroup!.trim().isNotEmpty ? 1 : 0) +
      (overdueOnly ? 1 : 0) +
      (dueThisMonthOnly ? 1 : 0) +
      (linkedToCardOnly ? 1 : 0);

  LendStatus get tabStatus => status ?? LendStatus.pending;

  LendListFilter get extrasCleared => LendListFilter(status: tabStatus);

  LendListFilter copyWith({
    LendRecordKind? kind,
    LendDirection? direction,
    LendStatus? status,
    String? purposeGroup,
    bool? overdueOnly,
    bool? dueThisMonthOnly,
    bool? linkedToCardOnly,
    bool clearKind = false,
    bool clearDirection = false,
    bool clearStatus = false,
    bool clearPurposeGroup = false,
  }) {
    return LendListFilter(
      kind: clearKind ? null : (kind ?? this.kind),
      direction: clearDirection ? null : (direction ?? this.direction),
      status: clearStatus ? null : (status ?? this.status),
      purposeGroup: clearPurposeGroup
          ? null
          : (purposeGroup ?? this.purposeGroup),
      overdueOnly: overdueOnly ?? this.overdueOnly,
      dueThisMonthOnly: dueThisMonthOnly ?? this.dueThisMonthOnly,
      linkedToCardOnly: linkedToCardOnly ?? this.linkedToCardOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LendListFilter &&
        other.kind == kind &&
        other.direction == direction &&
        other.status == status &&
        other.purposeGroup == purposeGroup &&
        other.overdueOnly == overdueOnly &&
        other.dueThisMonthOnly == dueThisMonthOnly &&
        other.linkedToCardOnly == linkedToCardOnly;
  }

  @override
  int get hashCode => Object.hash(
    kind,
    direction,
    status,
    purposeGroup,
    overdueOnly,
    dueThisMonthOnly,
    linkedToCardOnly,
  );
}

bool matchesLendFilter(LendRecord record, LendListFilter filter) {
  if (filter.kind != null && record.kind != filter.kind) return false;
  if (filter.direction != null && record.direction != filter.direction) {
    return false;
  }
  if (filter.status != null && record.status != filter.status) return false;
  final groupFilter = filter.purposeGroup?.trim().toLowerCase();
  if (groupFilter != null && groupFilter.isNotEmpty) {
    final group = record.purposeGroup?.trim().toLowerCase() ?? '';
    if (group != groupFilter) return false;
  }
  if (filter.overdueOnly && !record.isScheduleOverdue) return false;
  if (filter.dueThisMonthOnly && !record.isDueThisMonth) return false;
  if (filter.linkedToCardOnly && !record.hasLinkedCard) return false;
  return true;
}

/// Distinct purpose groups from current records (for chips / AI later).
List<String> purposeGroupsFrom(List<LendRecord> records) {
  final set = <String>{};
  for (final r in records) {
    final g = r.purposeGroup?.trim();
    if (g != null && g.isNotEmpty) set.add(g);
  }
  final list = set.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return list;
}

final filteredLendRecordsProvider = Provider<AsyncValue<List<LendRecord>>>((
  ref,
) {
  final filter = ref.watch(lendFilterProvider);
  final query = ref.watch(lendSearchQueryProvider);
  final records = ref.watch(lendRecordsProvider);
  return records.whenData((list) {
    return list.where((r) {
      if (!matchesLendFilter(r, filter)) return false;
      return matchesLendSearch(r, query);
    }).toList();
  });
});

class LendStatusCounts {
  const LendStatusCounts({
    required this.pending,
    required this.partial,
    required this.settled,
  });

  final int pending;
  final int partial;
  final int settled;

  int of(LendStatus status) => switch (status) {
    LendStatus.pending => pending,
    LendStatus.partial => partial,
    LendStatus.settled => settled,
  };
}

/// Counts per tab, using search + extra filters but not the active status tab.
final lendStatusCountsProvider = Provider<LendStatusCounts>((ref) {
  final filter = ref.watch(lendFilterProvider);
  final query = ref.watch(lendSearchQueryProvider);
  final records = ref.watch(lendRecordsProvider).valueOrNull ?? const [];
  final extras = filter.copyWith(clearStatus: true);
  var pending = 0;
  var partial = 0;
  var settled = 0;
  for (final record in records) {
    if (!matchesLendFilter(record, extras)) continue;
    if (!matchesLendSearch(record, query)) continue;
    switch (record.status) {
      case LendStatus.pending:
        pending++;
      case LendStatus.partial:
        partial++;
      case LendStatus.settled:
        settled++;
    }
  }
  return LendStatusCounts(pending: pending, partial: partial, settled: settled);
});

final investmentsProvider = StreamProvider<List<Investment>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  final repo = ref.watch(investmentRepositoryProvider);
  return Stream.fromFuture(
    user.getIdToken(),
  ).asyncExpand((_) => repo.watchAll());
});

final portfolioSummaryProvider = Provider<AsyncValue<PortfolioSummary>>((ref) {
  final investments = ref.watch(investmentsProvider);
  return investments.whenData((list) {
    final totalInvested = list.fold(0.0, (sum, i) => sum + i.totalInvested);
    final totalValue = list.fold(0.0, (sum, i) => sum + i.currentValue);
    final byType = <InvestmentType, List<Investment>>{};
    for (final inv in list) {
      byType.putIfAbsent(inv.type, () => []).add(inv);
    }
    return PortfolioSummary(
      investments: list,
      totalInvested: totalInvested,
      totalValue: totalValue,
      byType: byType,
    );
  });
});

class PortfolioSummary {
  const PortfolioSummary({
    required this.investments,
    required this.totalInvested,
    required this.totalValue,
    required this.byType,
  });

  final List<Investment> investments;
  final double totalInvested;
  final double totalValue;
  final Map<InvestmentType, List<Investment>> byType;

  double get totalGainLoss => totalValue - totalInvested;
  double get totalGainLossPercent =>
      totalInvested > 0 ? (totalGainLoss / totalInvested) * 100 : 0;
}

class LendController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return;
    await user.getIdToken();
    await _repairDirectRecordTransactions();
    await _repairLinkedCardPurchases();
  }

  Future<String?> add({
    required String personName,
    required double totalAmount,
    required LendDirection direction,
    LendRecordKind kind = LendRecordKind.cash,
    String? itemName,
    String? purposeGroup,
    double? monthlyEmiAmount,
    int? totalInstallments,
    DateTime? startDate,
    DateTime? dueDate,
    String? note,
    String? contactPhone,
    List<double>? installmentAmounts,
    double? principalAmount,
    double? interestRatePerHundred,
    int? financeTenureMonths,
    FinanceRepaymentStyle? financeRepaymentStyle,
    String? creditCardId,
    String? linkedBorrowedRecordId,
    String? existingPurchaseActivityId,
  }) async {
    if (totalAmount <= 0 || personName.trim().isEmpty) return null;

    final takenDate = startDate ?? DateTime.now();
    List<EmiInstallment> installments = const [];
    if (kind == LendRecordKind.emi &&
        monthlyEmiAmount != null &&
        monthlyEmiAmount > 0 &&
        totalInstallments != null &&
        totalInstallments > 0) {
      installments = buildEmiSchedule(
        startDate: takenDate,
        monthlyEmi: monthlyEmiAmount,
        count: totalInstallments,
        installmentAmounts: installmentAmounts,
      );
    }
    var financeInstallments = const <FinanceInstallment>[];
    if (kind == LendRecordKind.finance &&
        principalAmount != null &&
        principalAmount > 0 &&
        interestRatePerHundred != null &&
        interestRatePerHundred > 0 &&
        financeRepaymentStyle != null) {
      final reducing =
          financeRepaymentStyle == FinanceRepaymentStyle.reducingBalance;
      if (!reducing && financeTenureMonths != null && financeTenureMonths > 0) {
        financeInstallments = buildFinanceSchedule(
          principalAmount: principalAmount,
          ratePerHundredPerMonth: interestRatePerHundred,
          tenureMonths: financeTenureMonths,
          style: financeRepaymentStyle,
          startDate: takenDate,
        );
      }
    }

    final repo = ref.read(lendRepositoryProvider);
    final storedCard = storedCreditCardId(
      direction: direction,
      kind: kind,
      creditCardId: creditCardId,
    );
    var vendorLink =
        direction == LendDirection.lent && kind == LendRecordKind.emi
        ? linkedBorrowedRecordId
        : null;
    if (direction == LendDirection.lent && kind == LendRecordKind.emi) {
      final existing = await repo.getAll();
      existing.fold((_) {}, (list) {
        vendorLink = vendorOnSameCard(
          cardId: storedCard,
          vendorId: vendorLink,
          records: list,
        );
      });
    }
    final group = purposeGroup?.trim();
    var record = LendRecord(
      uuid: const Uuid().v4(),
      personName: personName.trim(),
      totalAmount: totalAmount,
      paidAmount: 0,
      direction: direction,
      status: LendStatus.pending,
      kind: kind,
      itemName: itemName?.trim(),
      purposeGroup: group == null || group.isEmpty ? null : group,
      monthlyEmiAmount: monthlyEmiAmount,
      totalInstallments: totalInstallments,
      installments: installments,
      principalAmount: principalAmount,
      interestRatePerHundred: interestRatePerHundred,
      financeTenureMonths: financeTenureMonths,
      financeRepaymentStyle: financeRepaymentStyle,
      financeInstallments: financeInstallments,
      date: takenDate,
      note: note,
      dueDate: dueDate,
      contactPhone: storedContactPhone(contactPhone),
      creditCardId: storedCard,
      linkedBorrowedRecordId: vendorLink,
    );
    record = LendRecord.withSyncedEmiTotals(record);
    record = LendRecord.withSyncedFinanceTotals(record);
    final result = await repo.add(record);
    if (result.isLeft()) return null;

    // Giving cash / paying someone's card comes from salary.
    if (direction == LendDirection.lent &&
        (kind == LendRecordKind.cash || kind == LendRecordKind.cardPurchase)) {
      await ref
          .read(transactionRepositoryProvider)
          .add(
            Transaction(
              uuid: const Uuid().v4(),
              title: 'Given · ${personName.trim()}',
              amount: totalAmount,
              type: TransactionType.expense,
              categoryId: 'bills',
              date: takenDate,
              note: itemName?.trim().isEmpty == true ? null : itemName?.trim(),
              paymentMethod: PaymentMethod.cash,
              lendRecordId: record.uuid,
            ),
          );
    }

    // Cash you took from someone lands in your hand — book it as In.
    if (direction == LendDirection.borrowed && kind == LendRecordKind.cash) {
      await ref
          .read(transactionRepositoryProvider)
          .add(
            Transaction(
              uuid: const Uuid().v4(),
              title: 'Taken · ${personName.trim()}',
              amount: totalAmount,
              type: TransactionType.income,
              categoryId: 'other_income',
              date: takenDate,
              note: itemName?.trim().isEmpty == true ? null : itemName?.trim(),
              paymentMethod: PaymentMethod.cash,
              lendRecordId: record.uuid,
            ),
          );
    }

    await _syncLinkedCardPurchase(
      record,
      preferActivityId: existingPurchaseActivityId,
    );
    return record.uuid;
  }

  /// Turns an existing card swipe into a borrowed EMI schedule.
  /// Does not post another purchase, so outstanding stays as it is.
  ///
  /// If [forPersonName] is set, also creates a lent EMI linked to that
  /// borrowed EMI so recoveries can be marked pass-through.
  Future<String?> convertCardPurchaseToEmi({
    required CreditCardActivity purchase,
    required String vendorName,
    required EmiSetupResult setup,
    required DateTime startDate,
    String? itemName,
    String? forPersonName,
  }) async {
    if (purchase.type != CreditCardActivityType.purchase) {
      return 'Only a purchase can convert to EMI.';
    }
    if (purchase.isLinkedToLend) {
      return 'This swipe is already linked to a record.';
    }
    if (!setup.isValid) return 'Enter a valid EMI setup.';
    if (vendorName.trim().isEmpty) return 'Enter who you owe (the bank).';

    final item = (itemName ?? purchase.title).trim();
    final borrowedId = await add(
      personName: vendorName.trim(),
      totalAmount: setup.totalAmount,
      direction: LendDirection.borrowed,
      kind: LendRecordKind.emi,
      itemName: item.isEmpty ? null : item,
      monthlyEmiAmount: setup.monthlyEmi,
      totalInstallments: setup.installments,
      installmentAmounts: setup.installmentAmounts,
      startDate: startDate,
      creditCardId: purchase.cardId,
      existingPurchaseActivityId: purchase.uuid,
    );
    if (borrowedId == null) return 'Could not create the EMI schedule.';

    final person = forPersonName?.trim();
    if (person != null && person.isNotEmpty) {
      final lentId = await add(
        personName: person,
        totalAmount: setup.totalAmount,
        direction: LendDirection.lent,
        kind: LendRecordKind.emi,
        itemName: item.isEmpty ? null : item,
        monthlyEmiAmount: setup.monthlyEmi,
        totalInstallments: setup.installments,
        installmentAmounts: setup.installmentAmounts,
        startDate: startDate,
        creditCardId: purchase.cardId,
        linkedBorrowedRecordId: borrowedId,
      );
      if (lentId == null) {
        return 'EMI is on the card, but the person record could not be added.';
      }
    }
    return null;
  }

  Future<bool> recordPayment(
    LendRecord record,
    double amount, {
    PaymentMethod paymentMethod = PaymentMethod.cash,
    bool logAgainstSalary = true,
  }) async {
    if (amount <= 0) return false;

    if (record.hasEmiSchedule) {
      final next = record.nextDueInstallment;
      if (next == null) return false;
      return recordEmiPayment(
        record,
        next.number,
        addonAmount: next.addonAmount,
        paidAmount: amount,
        paidDate: DateTime.now(),
        paymentMethod: paymentMethod,
        logAgainstSalary: logAgainstSalary,
      );
    }

    if (record.usesReducingBalance) {
      return recordReducingBalancePayment(
        record,
        paidAmount: amount,
        paidDate: DateTime.now(),
        paymentMethod: paymentMethod,
        logAgainstSalary: logAgainstSalary,
      );
    }

    if (record.hasFinanceSchedule) {
      final next = record.nextDueFinanceInstallment;
      if (next == null) return false;
      return recordFinancePayment(
        record,
        next.number,
        paidAmount: amount,
        paidDate: DateTime.now(),
        paymentMethod: paymentMethod,
        logAgainstSalary: logAgainstSalary,
      );
    }

    final paid = (record.paidAmount + amount).clamp(0.0, record.totalAmount);
    final updated = record.copyWith(
      paidAmount: paid,
      status: _statusFor(paid, record.totalAmount),
    );
    final result = await ref.read(lendRepositoryProvider).update(updated);
    if (result.isLeft()) return false;

    if (logAgainstSalary) {
      await _logCashMovement(
        record: record,
        amount: amount,
        date: DateTime.now(),
        paymentMethod: paymentMethod,
        title: record.isLent
            ? 'Received · ${record.personName}'
            : 'Repay · ${record.personName}',
      );
    }
    return true;
  }

  Future<bool> recordEmiPayment(
    LendRecord record,
    int installmentNumber, {
    required double addonAmount,
    required double paidAmount,
    DateTime? paidDate,
    String? note,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    bool logAgainstSalary = true,
    bool isPassThrough = false,
    bool settleLinkedBorrowed = true,
  }) async {
    if (!record.hasEmiSchedule || paidAmount < 0) return false;

    // Card EMIs are inside the statement. Pay bill marks them and is the
    // only outstanding drop. Ticking the schedule must not book salary or
    // post another card payment.
    if (!record.isLent && record.hasLinkedCard) return false;

    final previousPaid = record.installments
        .where((e) => e.number == installmentNumber)
        .map((e) => e.paidAmount)
        .cast<double>()
        .followedBy(const [0.0])
        .first;
    final delta = paidAmount - previousPaid;
    final collectsForCard =
        record.isLent &&
        (record.hasLinkedCard ||
            (record.linkedBorrowedRecordId != null &&
                record.linkedBorrowedRecordId!.isNotEmpty));
    final passThrough = isPassThrough || collectsForCard || !logAgainstSalary;

    final updatedInstallments = record.installments.map((emi) {
      if (emi.number != installmentNumber) return emi;
      return emi.copyWith(
        addonAmount: addonAmount,
        paidAmount: paidAmount,
        paidDate: paidDate ?? DateTime.now(),
        note: note?.trim(),
        clearNote: note == null || note.trim().isEmpty,
        isPassThrough: passThrough,
      );
    }).toList();

    var updated = record.copyWith(installments: updatedInstallments);
    updated = LendRecord.withSyncedEmiTotals(updated);
    final result = await ref.read(lendRepositoryProvider).update(updated);
    if (result.isLeft()) return false;

    if (delta > 0 && logAgainstSalary && !passThrough) {
      final label = record.itemName ?? record.personName;
      await _logCashMovement(
        record: record,
        amount: delta,
        date: paidDate ?? DateTime.now(),
        paymentMethod: paymentMethod,
        title: record.isLent
            ? 'Received · $label · EMI #$installmentNumber'
            : 'EMI #$installmentNumber · $label',
        note: note,
      );
    }

    if (passThrough) {
      await _clearCashflowForEmi(record, installmentNumber);
    }

    // Balu → you → vendor: settle linked borrowed EMI without cashflow.
    if (passThrough &&
        settleLinkedBorrowed &&
        record.isLent &&
        delta > 0 &&
        record.linkedBorrowedRecordId != null) {
      await _settleLinkedBorrowedEmi(
        linkedId: record.linkedBorrowedRecordId!,
        installmentNumber: installmentNumber,
        amount: delta,
        paidDate: paidDate ?? DateTime.now(),
        note: note,
      );
    }

    return true;
  }

  Future<void> _clearCashflowForEmi(
    LendRecord record,
    int installmentNumber,
  ) async {
    final marker = 'EMI #$installmentNumber';
    final txnsResult = await ref.read(transactionRepositoryProvider).getAll();
    final list = txnsResult.fold<List<Transaction>>(
      (_) => const [],
      (txns) => txns,
    );
    for (final t in list) {
      if (t.lendRecordId != record.uuid) continue;
      if (!t.title.contains(marker)) continue;
      await ref.read(transactionRepositoryProvider).delete(t.uuid);
    }
  }

  Future<void> _settleLinkedBorrowedEmi({
    required String linkedId,
    required int installmentNumber,
    required double amount,
    required DateTime paidDate,
    String? note,
  }) async {
    final all = await ref.read(lendRepositoryProvider).getAll();
    LendRecord? borrowed;
    all.fold((_) {}, (list) {
      for (final r in list) {
        if (r.uuid == linkedId && !r.isLent && r.hasEmiSchedule) {
          borrowed = r;
          break;
        }
      }
    });
    final vendor = borrowed;
    if (vendor == null) return;
    // The card statement pays this EMI. Collecting from the person must not
    // post a second card payment or mark the bank side ahead of Pay bill.
    if (vendor.hasLinkedCard) return;

    EmiInstallment? target;
    for (final emi in vendor.installments) {
      if (emi.number == installmentNumber) {
        target = emi;
        break;
      }
    }
    target ??= vendor.nextDueInstallment;
    if (target == null) return;

    final pay = (target.paidAmount + amount).clamp(0.0, target.needToPay);
    await recordEmiPayment(
      vendor,
      target.number,
      addonAmount: target.addonAmount,
      paidAmount: pay,
      paidDate: paidDate,
      note: note,
      logAgainstSalary: false,
      isPassThrough: true,
      settleLinkedBorrowed: false,
    );
  }

  Future<bool> updateEmiAddon(
    LendRecord record,
    int installmentNumber,
    double addonAmount,
  ) async {
    if (!record.hasEmiSchedule) return false;

    final updatedInstallments = record.installments.map((emi) {
      if (emi.number != installmentNumber) return emi;
      return emi.copyWith(addonAmount: addonAmount);
    }).toList();

    var updated = record.copyWith(installments: updatedInstallments);
    updated = LendRecord.withSyncedEmiTotals(updated);
    final result = await ref.read(lendRepositoryProvider).update(updated);
    return result.isRight();
  }

  Future<bool> recordFinancePayment(
    LendRecord record,
    int installmentNumber, {
    required double paidAmount,
    DateTime? paidDate,
    String? note,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    bool logAgainstSalary = true,
  }) async {
    if (!record.hasFinanceSchedule || paidAmount < 0) return false;

    var previousPaid = 0.0;
    for (final entry in record.financeInstallments) {
      if (entry.number == installmentNumber) {
        previousPaid = entry.paidAmount;
        break;
      }
    }
    final delta = paidAmount - previousPaid;

    final updatedInstallments = record.financeInstallments.map((entry) {
      if (entry.number != installmentNumber) return entry;
      return entry.copyWith(
        paidAmount: paidAmount,
        paidDate: paidDate ?? DateTime.now(),
        note: note?.trim(),
        clearNote: note == null || note.trim().isEmpty,
      );
    }).toList();

    var updated = record.copyWith(financeInstallments: updatedInstallments);
    updated = LendRecord.withSyncedFinanceTotals(updated);
    final result = await ref.read(lendRepositoryProvider).update(updated);
    if (result.isLeft()) return false;

    if (delta > 0 && logAgainstSalary) {
      final label = record.itemName ?? record.personName;
      await _logCashMovement(
        record: record,
        amount: delta,
        date: paidDate ?? DateTime.now(),
        paymentMethod: paymentMethod,
        title: record.isLent
            ? 'Received · $label · #$installmentNumber'
            : 'Finance #$installmentNumber · $label',
        note: note,
      );
    }
    return true;
  }

  Future<bool> recordReducingBalancePayment(
    LendRecord record, {
    required double paidAmount,
    DateTime? paidDate,
    String? note,
    FinancePaymentApplyTo applyTo = FinancePaymentApplyTo.auto,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    bool logAgainstSalary = true,
  }) async {
    if (!record.usesReducingBalance || paidAmount <= 0) return false;
    final principal = record.principalAmount;
    final rate = record.interestRatePerHundred;
    if (principal == null || principal <= 0 || rate == null || rate <= 0) {
      return false;
    }
    if (record.status == LendStatus.settled) return false;

    final payment = FinancePayment(
      uuid: const Uuid().v4(),
      date: paidDate ?? DateTime.now(),
      amount: paidAmount,
      applyTo: applyTo,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );
    var updated = record.copyWith(
      financePayments: [...record.financePayments, payment],
    );
    updated = LendRecord.withSyncedFinanceTotals(updated);
    final result = await ref.read(lendRepositoryProvider).update(updated);
    if (result.isLeft()) return false;

    if (logAgainstSalary) {
      final label = record.itemName ?? record.personName;
      await _logCashMovement(
        record: record,
        amount: paidAmount,
        date: payment.date,
        paymentMethod: paymentMethod,
        title: record.isLent
            ? 'Received · $label · Finance'
            : 'Finance repay · $label',
        note: note,
      );
    }
    return true;
  }

  /// Borrowed repay → salary expense (+ card pay if linked).
  /// Lent recovery → other income (not salary).
  Future<void> _logCashMovement({
    required LendRecord record,
    required double amount,
    required DateTime date,
    required PaymentMethod paymentMethod,
    required String title,
    String? note,
  }) async {
    if (amount <= 0) return;
    final method = paymentMethod == PaymentMethod.card
        ? PaymentMethod.cash
        : paymentMethod;
    final txnId = const Uuid().v4();

    if (record.isLent) {
      await ref
          .read(transactionRepositoryProvider)
          .add(
            Transaction(
              uuid: txnId,
              title: title,
              amount: amount,
              type: TransactionType.income,
              categoryId: 'other_income',
              date: date,
              note: note?.trim().isEmpty == true ? null : note?.trim(),
              paymentMethod: method,
              lendRecordId: record.uuid,
            ),
          );
      return;
    }

    await ref
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            uuid: txnId,
            title: title,
            amount: amount,
            type: TransactionType.expense,
            categoryId: 'bills',
            date: date,
            note: note?.trim().isEmpty == true ? null : note?.trim(),
            paymentMethod: method,
            lendRecordId: record.uuid,
          ),
        );

    await _postLinkedCardPayment(
      record: record,
      amount: amount,
      date: date,
      title: title,
      note: note,
      existingTransactionUuid: txnId,
    );
  }

  Future<void> _postLinkedCardPayment({
    required LendRecord record,
    required double amount,
    required DateTime date,
    required String title,
    String? note,
    String? existingTransactionUuid,
  }) async {
    final cardId = record.creditCardId;
    if (cardId == null || cardId.isEmpty || amount <= 0) return;
    await ref
        .read(creditCardControllerProvider)
        .recordActivity(
          cardId: cardId,
          type: CreditCardActivityType.payment,
          amount: amount,
          title: title,
          date: date,
          note: note,
          logAgainstSalary: false,
          existingTransactionUuid: existingTransactionUuid,
          linkedLendRecordId: record.uuid,
          affectsStatementDue: false,
        );
  }

  Future<bool> saveRecord(
    LendRecord record, {
    List<double>? installmentAmounts,
    DateTime? startDate,
  }) async {
    if (record.totalAmount <= 0 || record.personName.trim().isEmpty) {
      return false;
    }

    var updated = record.copyWith(
      personName: record.personName.trim(),
      itemName: record.itemName?.trim(),
      note: record.note?.trim(),
      date: startDate ?? record.date,
      clearItemName: record.itemName == null || record.itemName!.trim().isEmpty,
      clearNote: record.note == null || record.note!.trim().isEmpty,
    );

    if (updated.isEmi &&
        updated.monthlyEmiAmount != null &&
        updated.totalInstallments != null &&
        updated.totalInstallments! > 0) {
      final amounts =
          installmentAmounts ??
          List.filled(updated.totalInstallments!, updated.monthlyEmiAmount!);
      final schedule = updated.installments.isNotEmpty
          ? rebuildEmiSchedulePreservingPayments(
              startDate: updated.date,
              installmentAmounts: amounts,
              existing: updated.installments,
            )
          : buildEmiSchedule(
              startDate: updated.date,
              monthlyEmi: updated.monthlyEmiAmount!,
              count: updated.totalInstallments!,
              installmentAmounts: amounts,
            );
      updated = updated.copyWith(installments: schedule);
    } else if (updated.isEmi &&
        updated.installments.isEmpty &&
        updated.monthlyEmiAmount != null &&
        updated.totalInstallments != null &&
        updated.totalInstallments! > 0) {
      final schedule = buildEmiScheduleWithLegacyPaid(
        startDate: updated.date,
        monthlyEmi: updated.monthlyEmiAmount!,
        count: updated.totalInstallments!,
        legacyPaidAmount: updated.paidAmount,
      );
      updated = updated.copyWith(installments: schedule);
    }

    if (updated.isFinance &&
        updated.principalAmount != null &&
        updated.interestRatePerHundred != null &&
        updated.financeRepaymentStyle != null) {
      if (updated.usesReducingBalance) {
        updated = updated.copyWith(financeInstallments: const []);
      } else if (updated.financeTenureMonths != null &&
          updated.financeTenureMonths! > 0) {
        final fresh = buildFinanceSchedule(
          principalAmount: updated.principalAmount!,
          ratePerHundredPerMonth: updated.interestRatePerHundred!,
          tenureMonths: updated.financeTenureMonths!,
          style: updated.financeRepaymentStyle!,
          startDate: updated.date,
        );
        final schedule = updated.financeInstallments.isNotEmpty
            ? rebuildFinanceSchedulePreservingPayments(
                fresh: fresh,
                existing: updated.financeInstallments,
              )
            : fresh;
        updated = updated.copyWith(financeInstallments: schedule);
      }
    }

    if (updated.hasEmiSchedule) {
      updated = LendRecord.withSyncedEmiTotals(updated);
    } else if (updated.usesReducingBalance || updated.hasFinanceSchedule) {
      updated = LendRecord.withSyncedFinanceTotals(updated);
    } else {
      final paid = updated.paidAmount.clamp(0.0, updated.totalAmount);
      updated = updated.copyWith(
        paidAmount: paid,
        status: _statusFor(paid, updated.totalAmount),
      );
    }

    final result = await ref.read(lendRepositoryProvider).update(updated);
    if (!result.isRight()) return false;

    if (!updated.hasEmiSchedule &&
        !updated.hasFinanceSchedule &&
        !updated.usesReducingBalance) {
      await _syncDirectRecordTransactions(updated);
    }
    await _syncLinkedCardPurchase(updated);
    return true;
  }

  Future<bool> saveContactPhone(LendRecord record, String? phone) async {
    final stored = storedContactPhone(phone);
    if (stored == record.contactPhone) return true;
    final result = await ref
        .read(lendRepositoryProvider)
        .update(
          record.copyWith(
            contactPhone: stored,
            clearContactPhone: stored == null,
          ),
        );
    return result.isRight();
  }

  bool _shouldLinkCardPurchase(LendRecord record) {
    return postsCardPurchase(
      direction: record.direction,
      kind: record.kind,
      creditCardId: record.creditCardId,
    );
  }

  String _cardPurchaseTitle(LendRecord record) {
    final item = record.itemName?.trim();
    if (item != null && item.isNotEmpty) {
      return record.isEmi ? 'EMI · $item' : item;
    }
    return record.isEmi
        ? 'EMI · ${record.personName}'
        : 'Card purchase · ${record.personName}';
  }

  Future<void> _repairLinkedCardPurchases() async {
    final recordsResult = await ref.read(lendRepositoryProvider).getAll();
    final records = recordsResult.fold<List<LendRecord>>(
      (_) => const [],
      (items) => items,
    );
    if (records.isEmpty) return;

    final activities = await ref
        .read(creditCardRepositoryProvider)
        .watchActivities()
        .first;
    for (final record in records) {
      final hasPurchase = activities.any(
        (a) =>
            a.linkedLendRecordId == record.uuid &&
            a.type == CreditCardActivityType.purchase,
      );
      if (!_shouldLinkCardPurchase(record) && !hasPurchase) continue;
      await _syncLinkedCardPurchase(record);
    }
  }

  /// Keep the card's purchase row in sync with a borrowed EMI / card buy.
  /// Attaches an existing swipe when one matches so outstanding is not doubled.
  Future<void> _syncLinkedCardPurchase(
    LendRecord record, {
    List<CreditCardActivity>? activities,
    String? preferActivityId,
  }) async {
    try {
      final acts =
          activities ??
          await ref.read(creditCardRepositoryProvider).watchActivities().first;
      final shouldLink = _shouldLinkCardPurchase(record);
      final cardId = record.creditCardId;
      final title = _cardPurchaseTitle(record);
      final amount = record.totalAmount;

      final linkedPurchases = acts
          .where(
            (a) =>
                a.linkedLendRecordId == record.uuid &&
                a.type == CreditCardActivityType.purchase,
          )
          .toList();

      if (!shouldLink || cardId == null || cardId.isEmpty) {
        for (final activity in linkedPurchases) {
          await ref
              .read(creditCardControllerProvider)
              .deleteActivity(activity.uuid);
        }
        return;
      }

      final attach = findPurchaseToLink(
        activities: acts,
        cardId: cardId,
        amount: amount,
        date: record.date,
        preferActivityId: preferActivityId,
        alreadyLinkedToRecordId: record.uuid,
      );

      for (final activity in linkedPurchases) {
        if (attach != null && activity.uuid == attach.uuid) continue;
        await ref
            .read(creditCardControllerProvider)
            .deleteActivity(activity.uuid);
      }

      if (attach != null) {
        final needsUpdate =
            attach.linkedLendRecordId != record.uuid || attach.title != title;
        if (needsUpdate) {
          await ref
              .read(creditCardControllerProvider)
              .linkActivityToLend(
                activityUuid: attach.uuid,
                lendRecordId: record.uuid,
                title: title,
                note: record.isEmi
                    ? 'Borrowed EMI · ${record.personName}'
                    : 'Card purchase · ${record.personName}',
              );
        }
        return;
      }

      await ref
          .read(creditCardControllerProvider)
          .recordActivity(
            cardId: cardId,
            type: CreditCardActivityType.purchase,
            amount: amount,
            title: title,
            date: record.date,
            note: record.isEmi
                ? 'Borrowed EMI · ${record.personName}'
                : 'Card purchase · ${record.personName}',
            logAgainstSalary: false,
            linkedLendRecordId: record.uuid,
            enforceLimit: false,
          );
    } catch (_) {
      // EMI record stays even if the card post fails; repair retries later.
    }
  }

  Future<void> _repairDirectRecordTransactions() async {
    final recordsResult = await ref.read(lendRepositoryProvider).getAll();
    final records = recordsResult.fold<List<LendRecord>>(
      (_) => const [],
      (items) => items,
    );
    if (records.isEmpty) return;

    final txnsResult = await ref.read(transactionRepositoryProvider).getAll();
    final txns = txnsResult.fold<List<Transaction>>(
      (_) => const [],
      (items) => items,
    );

    for (final record in records) {
      if (record.hasEmiSchedule || record.isFinance) {
        continue;
      }

      if (record.isLent) {
        if (record.kind != LendRecordKind.cash &&
            record.kind != LendRecordKind.cardPurchase) {
          continue;
        }
        var hasGiven = false;
        for (final t in txns) {
          if (t.lendRecordId != record.uuid) continue;
          if (t.type == TransactionType.expense &&
              t.title.startsWith('Given ·')) {
            hasGiven = true;
            break;
          }
        }
        if (hasGiven) continue;
        await ref
            .read(transactionRepositoryProvider)
            .add(
              Transaction(
                uuid: '${record.uuid}_given',
                title: 'Given · ${record.personName}',
                amount: record.totalAmount,
                type: TransactionType.expense,
                categoryId: 'bills',
                date: record.date,
                note: record.itemName?.trim().isEmpty == true
                    ? null
                    : record.itemName?.trim(),
                paymentMethod: PaymentMethod.cash,
                lendRecordId: record.uuid,
              ),
            );
        continue;
      }

      if (record.kind != LendRecordKind.cash) continue;
      var hasTaken = false;
      for (final t in txns) {
        if (t.lendRecordId != record.uuid) continue;
        if (t.type == TransactionType.income && t.title.startsWith('Taken ·')) {
          hasTaken = true;
          break;
        }
      }
      if (hasTaken) continue;
      await ref
          .read(transactionRepositoryProvider)
          .add(
            Transaction(
              uuid: '${record.uuid}_taken',
              title: 'Taken · ${record.personName}',
              amount: record.totalAmount,
              type: TransactionType.income,
              categoryId: 'other_income',
              date: record.date,
              note: record.itemName?.trim().isEmpty == true
                  ? null
                  : record.itemName?.trim(),
              paymentMethod: PaymentMethod.cash,
              lendRecordId: record.uuid,
            ),
          );
    }
  }

  Future<void> _syncDirectRecordTransactions(LendRecord record) async {
    final txnRepo = ref.read(transactionRepositoryProvider);
    final txnsResult = await txnRepo.getAll();
    final existing = txnsResult.fold<List<Transaction>>(
      (_) => const [],
      (r) => r,
    );

    for (final t in existing) {
      if (t.lendRecordId == record.uuid) {
        await txnRepo.delete(t.uuid);
      }
    }

    if (record.isLent &&
        (record.kind == LendRecordKind.cash ||
            record.kind == LendRecordKind.cardPurchase)) {
      await txnRepo.add(
        Transaction(
          uuid: '${record.uuid}_given',
          title: 'Given · ${record.personName}',
          amount: record.totalAmount,
          type: TransactionType.expense,
          categoryId: 'bills',
          date: record.date,
          note: record.itemName?.trim().isEmpty == true
              ? null
              : record.itemName?.trim(),
          paymentMethod: PaymentMethod.cash,
          lendRecordId: record.uuid,
        ),
      );
    }

    if (!record.isLent && record.kind == LendRecordKind.cash) {
      await txnRepo.add(
        Transaction(
          uuid: '${record.uuid}_taken',
          title: 'Taken · ${record.personName}',
          amount: record.totalAmount,
          type: TransactionType.income,
          categoryId: 'other_income',
          date: record.date,
          note: record.itemName?.trim().isEmpty == true
              ? null
              : record.itemName?.trim(),
          paymentMethod: PaymentMethod.cash,
          lendRecordId: record.uuid,
        ),
      );
    }

    if (record.paidAmount > 0) {
      await txnRepo.add(
        Transaction(
          uuid: '${record.uuid}_settled',
          title: record.isLent
              ? 'Received · ${record.personName}'
              : 'Repay · ${record.personName}',
          amount: record.paidAmount,
          type: record.isLent
              ? TransactionType.income
              : TransactionType.expense,
          categoryId: record.isLent ? 'other_income' : 'bills',
          date: DateTime.now(),
          paymentMethod: PaymentMethod.cash,
          lendRecordId: record.uuid,
        ),
      );
    }
  }

  LendStatus _statusFor(double paid, double total) {
    if (paid >= total) return LendStatus.settled;
    if (paid > 0) return LendStatus.partial;
    return LendStatus.pending;
  }

  Future<bool> delete(String uuid) async {
    final acts = await ref
        .read(creditCardRepositoryProvider)
        .watchActivities()
        .first;
    for (final a in acts) {
      if (a.linkedLendRecordId == uuid) {
        await ref.read(creditCardRepositoryProvider).deleteActivity(a.uuid);
        final linked = a.linkedTransactionUuid;
        if (linked != null && linked.isNotEmpty) {
          await ref.read(transactionRepositoryProvider).delete(linked);
        }
      }
    }
    final txnsResult = await ref.read(transactionRepositoryProvider).getAll();
    final txns = txnsResult.fold<List<Transaction>>((_) => const [], (r) => r);
    for (final t in txns) {
      if (t.lendRecordId == uuid) {
        await ref.read(transactionRepositoryProvider).delete(t.uuid);
      }
    }
    final result = await ref.read(lendRepositoryProvider).delete(uuid);
    return result.isRight();
  }
}

final lendControllerProvider = AsyncNotifierProvider<LendController, void>(
  LendController.new,
);

class InvestmentController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> add({
    required String name,
    required InvestmentType type,
    required InvestmentPlan plan,
    required double investedAmount,
    required double currentValue,
    DateTime? investedDate,
    DateTime? sipStartDate,
    int? sipPayDay,
    double? currentSipAmount,
    SipStatus sipStatus = SipStatus.live,
    SavingsPlace? savingsPlace,
  }) async {
    if (name.trim().isEmpty || investedAmount <= 0) return false;
    final isSavings = type == InvestmentType.savings;
    final investment = Investment(
      uuid: const Uuid().v4(),
      name: name.trim(),
      type: type,
      plan: isSavings ? InvestmentPlan.oneTime : plan,
      investedAmount: investedAmount,
      currentValue: isSavings ? investedAmount : currentValue,
      lastUpdated: DateTime.now(),
      investedDate: investedDate,
      sipStartDate: sipStartDate,
      sipPayDay: sipPayDay,
      currentSipAmount: currentSipAmount,
      sipStatus: plan == InvestmentPlan.sip ? sipStatus : SipStatus.live,
      savingsPlace: type == InvestmentType.savings
          ? (savingsPlace ?? SavingsPlace.bank)
          : null,
    );
    final result = await ref.read(investmentRepositoryProvider).add(investment);
    return result.isRight();
  }

  Future<bool> updateValue(Investment investment, double currentValue) async {
    if (currentValue < 0) return false;
    final updated = investment.copyWith(
      currentValue: currentValue,
      lastUpdated: DateTime.now(),
    );
    final result = await ref.read(investmentRepositoryProvider).update(updated);
    return result.isRight();
  }

  /// Records (or adjusts) this month's SIP installment.
  /// Adds the payment into invested amount + current value, and cashflow.
  Future<bool> recordSipPayment(
    Investment investment, {
    required double amount,
    required DateTime paidOn,
  }) async {
    if (!investment.isSip || amount <= 0) return false;

    final paidDate = DateTime(paidOn.year, paidOn.month, paidOn.day, 12);

    final repo = ref.read(investmentRepositoryProvider);
    final latestResult = await repo.getAll();
    Investment latest = investment;
    latestResult.fold((_) {}, (list) {
      for (final item in list) {
        if (item.uuid == investment.uuid) {
          latest = item;
          break;
        }
      }
    });

    // First, fold any older unsynced payments into invested/current.
    latest = latest.syncedSipTotals();

    final existing = latest.paymentInMonth(paidDate);
    final previousAmount = existing?.amount ?? 0;
    final alreadyInCurrent = existing?.addedToCurrent ?? false;
    final alreadyInInvested = existing?.addedToInvested ?? false;

    double currentDelta;
    if (existing == null) {
      currentDelta = amount;
    } else if (!alreadyInCurrent) {
      currentDelta = amount;
    } else {
      currentDelta = amount - previousAmount;
    }

    double investedDelta;
    if (existing == null) {
      investedDelta = amount;
    } else if (!alreadyInInvested) {
      investedDelta = amount;
    } else {
      investedDelta = amount - previousAmount;
    }

    final payments =
        latest.sipPayments
            .where((p) => !latest.isSameMonth(p.date, paidDate))
            .toList()
          ..add(
            SipPayment(
              date: paidDate,
              amount: amount,
              addedToCurrent: true,
              addedToInvested: true,
            ),
          );

    final newCurrent = latest.currentValue + currentDelta;
    final newInvested = latest.investedAmount + investedDelta;
    final updated = latest.copyWith(
      investedAmount: newInvested < 0 ? 0 : newInvested,
      currentValue: newCurrent < 0 ? 0 : newCurrent,
      sipPayments: payments,
      lastUpdated: DateTime.now(),
    );

    final result = await repo.update(updated);
    if (!result.isRight()) return false;

    final txnId =
        'sip_${latest.uuid}_${paidDate.year}_${paidDate.month.toString().padLeft(2, '0')}';
    final txn = Transaction(
      uuid: txnId,
      title: latest.isSavings
          ? 'Deposit · ${latest.name}'
          : 'SIP · ${latest.name}',
      amount: amount,
      type: TransactionType.expense,
      categoryId: 'other_expense',
      date: paidDate,
      paymentMethod: latest.savingsPlace == SavingsPlace.cash
          ? PaymentMethod.cash
          : PaymentMethod.bankTransfer,
      investmentId: latest.uuid,
    );
    final txnRepo = ref.read(transactionRepositoryProvider);
    final existingTxn = await txnRepo.getAll();
    final hasTxn = existingTxn.fold(
      (_) => false,
      (list) => list.any((t) => t.uuid == txnId),
    );
    if (hasTxn) {
      await txnRepo.update(txn);
    } else {
      await txnRepo.add(txn);
    }

    return true;
  }

  /// Add, withdraw, or set the live balance on a cash / bank savings holding.
  Future<bool> recordSavingsMovement(
    Investment investment, {
    required SavingsMovement kind,
    required double amount,
    DateTime? date,
  }) async {
    if (!investment.isSavings || investment.isSip || amount < 0) return false;
    if (kind != SavingsMovement.setBalance && amount <= 0) return false;

    final when = date ?? DateTime.now();
    final updated = investment.applySavingsMovement(
      kind: kind,
      amount: amount,
      lastUpdated: when,
    );
    final result = await ref.read(investmentRepositoryProvider).update(updated);
    if (!result.isRight()) return false;

    if (kind != SavingsMovement.deposit) return true;

    final createdThisMonth =
        investment.investedDate != null &&
        investment.isSameMonth(investment.investedDate!, when);
    if (createdThisMonth) return true;

    final txn = Transaction(
      uuid: const Uuid().v4(),
      title: 'Savings · ${investment.name}',
      amount: amount,
      type: TransactionType.expense,
      categoryId: 'other_expense',
      date: DateTime(when.year, when.month, when.day, 12),
      paymentMethod: investment.savingsPlace == SavingsPlace.cash
          ? PaymentMethod.cash
          : PaymentMethod.bankTransfer,
      investmentId: investment.uuid,
    );
    await ref.read(transactionRepositoryProvider).add(txn);
    return true;
  }

  Future<bool> saveInvestment(Investment investment) async {
    if (investment.name.trim().isEmpty || investment.investedAmount <= 0) {
      return false;
    }
    if (investment.currentValue < 0) return false;
    final updated = investment.copyWith(
      name: investment.name.trim(),
      lastUpdated: DateTime.now(),
    );
    final result = await ref.read(investmentRepositoryProvider).update(updated);
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final txnsResult = await ref.read(transactionRepositoryProvider).getAll();
    final txns = txnsResult.fold<List<Transaction>>((_) => const [], (r) => r);
    for (final t in txns) {
      if (t.investmentId == uuid) {
        await ref.read(transactionRepositoryProvider).delete(t.uuid);
      }
    }

    final result = await ref.read(investmentRepositoryProvider).delete(uuid);
    return result.isRight();
  }
}

final investmentControllerProvider =
    AsyncNotifierProvider<InvestmentController, void>(InvestmentController.new);
