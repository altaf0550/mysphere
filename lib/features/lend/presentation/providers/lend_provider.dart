import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:uuid/uuid.dart';

final lendRecordsProvider = StreamProvider<List<LendRecord>>((ref) {
  final repo = ref.watch(lendRepositoryProvider);
  return repo.watchAll();
});

final lendFilterProvider = StateProvider<LendRecordKind?>((ref) => null);

final filteredLendRecordsProvider = Provider<AsyncValue<List<LendRecord>>>((ref) {
  final filter = ref.watch(lendFilterProvider);
  final records = ref.watch(lendRecordsProvider);
  return records.whenData((list) {
    if (filter == null) return list;
    return list.where((r) => r.kind == filter).toList();
  });
});

final investmentsProvider = StreamProvider<List<Investment>>((ref) {
  final repo = ref.watch(investmentRepositoryProvider);
  return repo.watchAll();
});

final portfolioSummaryProvider = Provider<AsyncValue<PortfolioSummary>>((ref) {
  final investments = ref.watch(investmentsProvider);
  return investments.whenData((list) {
    final totalInvested =
        list.fold(0.0, (sum, i) => sum + i.investedAmount);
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
  Future<void> build() async {}

  Future<bool> add({
    required String personName,
    required double totalAmount,
    required LendDirection direction,
    LendRecordKind kind = LendRecordKind.cash,
    String? itemName,
    double? monthlyEmiAmount,
    int? totalInstallments,
    String? note,
  }) async {
    if (totalAmount <= 0 || personName.trim().isEmpty) return false;
    final repo = ref.read(lendRepositoryProvider);
    final record = LendRecord(
      uuid: const Uuid().v4(),
      personName: personName.trim(),
      totalAmount: totalAmount,
      paidAmount: 0,
      direction: direction,
      status: LendStatus.pending,
      kind: kind,
      itemName: itemName?.trim(),
      monthlyEmiAmount: monthlyEmiAmount,
      totalInstallments: totalInstallments,
      date: DateTime.now(),
      note: note,
    );
    final result = await repo.add(record);
    return result.isRight();
  }

  Future<bool> recordPayment(LendRecord record, double amount) async {
    if (amount <= 0) return false;
    final paid = (record.paidAmount + amount).clamp(0.0, record.totalAmount);
    final status = _statusFor(paid, record.totalAmount);

    var paidInstallments = record.paidInstallments;
    if (record.isEmi &&
        record.monthlyEmiAmount != null &&
        record.monthlyEmiAmount! > 0) {
      final newInstallments = (paid / record.monthlyEmiAmount!)
          .floor()
          .clamp(0, record.totalInstallments ?? 999);
      paidInstallments = newInstallments;
    }

    final updated = record.copyWith(
      paidAmount: paid,
      status: status,
      paidInstallments: paidInstallments,
    );
    final result = await ref.read(lendRepositoryProvider).update(updated);
    return result.isRight();
  }

  Future<bool> saveRecord(LendRecord record) async {
    if (record.totalAmount <= 0 || record.personName.trim().isEmpty) {
      return false;
    }
    final paid = record.paidAmount.clamp(0.0, record.totalAmount);
    final updated = record.copyWith(
      personName: record.personName.trim(),
      paidAmount: paid,
      status: _statusFor(paid, record.totalAmount),
      itemName: record.itemName?.trim(),
      note: record.note?.trim(),
      clearItemName: record.itemName == null || record.itemName!.trim().isEmpty,
      clearNote: record.note == null || record.note!.trim().isEmpty,
    );
    final result = await ref.read(lendRepositoryProvider).update(updated);
    return result.isRight();
  }

  LendStatus _statusFor(double paid, double total) {
    if (paid >= total) return LendStatus.settled;
    if (paid > 0) return LendStatus.partial;
    return LendStatus.pending;
  }

  Future<bool> delete(String uuid) async {
    final result = await ref.read(lendRepositoryProvider).delete(uuid);
    return result.isRight();
  }
}

final lendControllerProvider =
    AsyncNotifierProvider<LendController, void>(LendController.new);

class InvestmentController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> add({
    required String name,
    required InvestmentType type,
    required double investedAmount,
    required double currentValue,
  }) async {
    if (name.trim().isEmpty || investedAmount <= 0) return false;
    final investment = Investment(
      uuid: const Uuid().v4(),
      name: name.trim(),
      type: type,
      investedAmount: investedAmount,
      currentValue: currentValue,
      lastUpdated: DateTime.now(),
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
    final result =
        await ref.read(investmentRepositoryProvider).update(updated);
    return result.isRight();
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
    final result =
        await ref.read(investmentRepositoryProvider).update(updated);
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final result = await ref.read(investmentRepositoryProvider).delete(uuid);
    return result.isRight();
  }
}

final investmentControllerProvider =
    AsyncNotifierProvider<InvestmentController, void>(InvestmentController.new);
