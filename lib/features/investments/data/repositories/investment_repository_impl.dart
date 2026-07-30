import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/investments/data/models/investment_model.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';

abstract class InvestmentRepository {
  Future<Result<List<Investment>>> getAll();
  Future<Result<Investment>> add(Investment investment);
  Future<Result<Investment>> update(Investment investment);
  Future<Result<void>> delete(String uuid);
  Stream<List<Investment>> watchAll();
}

class InvestmentRepositoryImpl implements InvestmentRepository {
  InvestmentRepositoryImpl();

  @override
  Future<Result<List<Investment>>> getAll() async {
    try {
      return Right(_all());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<Investment>> add(Investment investment) async {
    try {
      final map = _toMap(investment);
      await HiveBoxes.investmentsBox.put(investment.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<Investment>> update(Investment investment) async {
    try {
      if (!HiveBoxes.investmentsBox.containsKey(investment.uuid)) {
        return const Left(NotFoundFailure());
      }
      final map = _toMap(investment);
      await HiveBoxes.investmentsBox.put(investment.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await HiveBoxes.investmentsBox.delete(uuid);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<List<Investment>> watchAll() async* {
    yield _all();
    await for (final _ in HiveBoxes.investmentsBox.watch()) {
      yield _all();
    }
  }

  List<Investment> _all() {
    return HiveBoxes.investmentsBox.values
        .map((m) => _fromMap(Map<String, dynamic>.from(m)))
        .toList()
      ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
  }

  Investment _fromMap(Map<String, dynamic> m) => Investment(
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        type: parseInvestmentType(m['type'] as String),
        plan: parseInvestmentPlan(m['plan'] as String?),
        investedAmount: (m['investedAmount'] as num).toDouble(),
        currentValue: (m['currentValue'] as num).toDouble(),
        lastUpdated: DateTime.parse(m['lastUpdated'] as String),
        investedDate: m['investedDate'] != null
            ? DateTime.parse(m['investedDate'] as String)
            : null,
        sipStartDate: m['sipStartDate'] != null
            ? DateTime.parse(m['sipStartDate'] as String)
            : null,
        currentSipAmount: (m['currentSipAmount'] as num?)?.toDouble(),
      );

  Map<String, dynamic> _toMap(Investment investment) => investmentToMap(
        uuid: investment.uuid,
        name: investment.name,
        type: investment.type,
        plan: investment.plan,
        investedAmount: investment.investedAmount,
        currentValue: investment.currentValue,
        lastUpdated: investment.lastUpdated,
        investedDate: investment.investedDate,
        sipStartDate: investment.sipStartDate,
        currentSipAmount: investment.currentSipAmount,
      );
}
