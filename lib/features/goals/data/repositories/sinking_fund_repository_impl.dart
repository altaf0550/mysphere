import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/goals/data/models/sinking_fund_model.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

abstract class SinkingFundRepository {
  Future<Result<List<SinkingFund>>> getAll();
  Future<Result<SinkingFund>> add(SinkingFund fund);
  Future<Result<SinkingFund>> update(SinkingFund fund);
  Future<Result<void>> delete(String uuid);
  Stream<List<SinkingFund>> watchAll();
}

class SinkingFundRepositoryImpl implements SinkingFundRepository {
  SinkingFundRepositoryImpl();

  @override
  Future<Result<List<SinkingFund>>> getAll() async {
    try {
      return Right(_all());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<SinkingFund>> add(SinkingFund fund) async {
    try {
      final map = sinkingFundToMap(
        uuid: fund.uuid,
        name: fund.name,
        targetAmount: fund.targetAmount,
        savedAmount: fund.savedAmount,
        targetDate: fund.targetDate,
        description: fund.description,
        iconName: fund.iconName,
      );
      await HiveBoxes.sinkingFundsBox.put(fund.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<SinkingFund>> update(SinkingFund fund) async {
    try {
      if (!HiveBoxes.sinkingFundsBox.containsKey(fund.uuid)) {
        return const Left(NotFoundFailure());
      }
      final map = sinkingFundToMap(
        uuid: fund.uuid,
        name: fund.name,
        targetAmount: fund.targetAmount,
        savedAmount: fund.savedAmount,
        targetDate: fund.targetDate,
        description: fund.description,
        iconName: fund.iconName,
      );
      await HiveBoxes.sinkingFundsBox.put(fund.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await HiveBoxes.sinkingFundsBox.delete(uuid);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<List<SinkingFund>> watchAll() async* {
    yield _all();
    await for (final _ in HiveBoxes.sinkingFundsBox.watch()) {
      yield _all();
    }
  }

  List<SinkingFund> _all() {
    return HiveBoxes.sinkingFundsBox.values
        .map((m) => _fromMap(Map<String, dynamic>.from(m)))
        .toList();
  }

  SinkingFund _fromMap(Map<String, dynamic> m) => SinkingFund(
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        targetAmount: (m['targetAmount'] as num).toDouble(),
        savedAmount: (m['savedAmount'] as num).toDouble(),
        targetDate: DateTime.parse(m['targetDate'] as String),
        description: m['description'] as String?,
        iconName: m['iconName'] as String?,
      );
}
