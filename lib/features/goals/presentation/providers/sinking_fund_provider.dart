import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/goals/domain/entities/sinking_fund_contribution.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:uuid/uuid.dart';

final sinkingFundsProvider = StreamProvider<List<SinkingFund>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  final repo = ref.watch(sinkingFundRepositoryProvider);
  return Stream.fromFuture(
    user.getIdToken(),
  ).asyncExpand((_) => repo.watchAll());
});

class SinkingFundController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> add({
    required String name,
    required double targetAmount,
    required DateTime targetDate,
    double savedAmount = 0,
    DateTime? initialSavedDate,
    String? description,
  }) async {
    if (targetAmount <= 0 || name.trim().isEmpty) return false;

    final contributions = <SinkingFundContribution>[];
    if (savedAmount > 0) {
      contributions.add(
        SinkingFundContribution(
          uuid: const Uuid().v4(),
          amount: savedAmount,
          date: initialSavedDate ?? DateTime.now(),
        ),
      );
    }

    final fund = SinkingFund.withSyncedTotals(
      SinkingFund(
        uuid: const Uuid().v4(),
        name: name.trim(),
        targetAmount: targetAmount,
        savedAmount: savedAmount,
        targetDate: targetDate,
        description: description?.trim().isEmpty == true
            ? null
            : description?.trim(),
        contributions: contributions,
      ),
    );
    final result = await ref.read(sinkingFundRepositoryProvider).add(fund);
    return result.isRight();
  }

  Future<bool> saveFund(SinkingFund fund) async {
    final result = await ref
        .read(sinkingFundRepositoryProvider)
        .update(SinkingFund.withSyncedTotals(fund));
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final result = await ref.read(sinkingFundRepositoryProvider).delete(uuid);
    return result.isRight();
  }

  Future<bool> recordContribution(
    SinkingFund fund,
    double amount, {
    DateTime? date,
    String? note,
  }) async {
    if (amount <= 0) return false;
    final nextSaved = fund.savedAmount + amount;
    if (nextSaved > fund.targetAmount + 0.001) return false;

    final contribution = SinkingFundContribution(
      uuid: const Uuid().v4(),
      amount: amount,
      date: date ?? DateTime.now(),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );

    final updated = SinkingFund.withSyncedTotals(
      fund.copyWith(contributions: [...fund.contributions, contribution]),
    );
    return saveFund(updated);
  }
}

final sinkingFundControllerProvider =
    AsyncNotifierProvider<SinkingFundController, void>(
      SinkingFundController.new,
    );
