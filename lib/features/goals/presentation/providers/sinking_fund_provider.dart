import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:uuid/uuid.dart';

final sinkingFundsProvider = StreamProvider<List<SinkingFund>>((ref) {
  final repo = ref.watch(sinkingFundRepositoryProvider);
  return repo.watchAll();
});

class SinkingFundController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> add({
    required String name,
    required double targetAmount,
    required DateTime targetDate,
    double savedAmount = 0,
    String? description,
  }) async {
    if (targetAmount <= 0 || name.trim().isEmpty) return false;
    final fund = SinkingFund(
      uuid: const Uuid().v4(),
      name: name.trim(),
      targetAmount: targetAmount,
      savedAmount: savedAmount,
      targetDate: targetDate,
      description: description?.trim().isEmpty == true ? null : description?.trim(),
    );
    final result = await ref.read(sinkingFundRepositoryProvider).add(fund);
    return result.isRight();
  }

  Future<bool> saveFund(SinkingFund fund) async {
    final result = await ref.read(sinkingFundRepositoryProvider).update(fund);
    return result.isRight();
  }

  Future<bool> delete(String uuid) async {
    final result = await ref.read(sinkingFundRepositoryProvider).delete(uuid);
    return result.isRight();
  }

  Future<bool> recordContribution(SinkingFund fund, double amount) async {
    if (amount <= 0) return false;
    final updated = fund.copyWith(
      savedAmount: (fund.savedAmount + amount).clamp(0, fund.targetAmount),
    );
    return saveFund(updated);
  }
}

final sinkingFundControllerProvider =
    AsyncNotifierProvider<SinkingFundController, void>(
  SinkingFundController.new,
);
