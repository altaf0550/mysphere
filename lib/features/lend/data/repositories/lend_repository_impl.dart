import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/lend/data/models/lend_record_model.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

abstract class LendRepository {
  Future<Result<List<LendRecord>>> getAll();
  Future<Result<LendRecord>> add(LendRecord record);
  Future<Result<LendRecord>> update(LendRecord record);
  Future<Result<void>> delete(String uuid);
  Stream<List<LendRecord>> watchAll();
}

class LendRepositoryImpl implements LendRepository {
  LendRepositoryImpl();

  @override
  Future<Result<List<LendRecord>>> getAll() async {
    try {
      return Right(_allSorted());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<LendRecord>> add(LendRecord record) async {
    try {
      final map = _toMap(record);
      await HiveBoxes.lendRecordsBox.put(record.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<LendRecord>> update(LendRecord record) async {
    try {
      if (!HiveBoxes.lendRecordsBox.containsKey(record.uuid)) {
        return const Left(NotFoundFailure());
      }
      final map = _toMap(record);
      await HiveBoxes.lendRecordsBox.put(record.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await HiveBoxes.lendRecordsBox.delete(uuid);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<List<LendRecord>> watchAll() async* {
    yield _allSorted();
    await for (final _ in HiveBoxes.lendRecordsBox.watch()) {
      yield _allSorted();
    }
  }

  List<LendRecord> _allSorted() {
    return HiveBoxes.lendRecordsBox.values
        .map((m) => _fromMap(Map<String, dynamic>.from(m)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  LendRecord _fromMap(Map<String, dynamic> m) {
    final installments = parseInstallments(m['installments']);
    final financeInstallments = parseFinanceInstallments(m['financeInstallments']);
    final record = LendRecord(
      uuid: m['uuid'] as String,
      personName: m['personName'] as String,
      totalAmount: (m['totalAmount'] as num).toDouble(),
      paidAmount: (m['paidAmount'] as num).toDouble(),
      direction: parseLendDirection(m['direction'] as String),
      status: parseLendStatus(m['status'] as String),
      kind: parseLendRecordKind(m['kind'] as String?),
      itemName: m['itemName'] as String?,
      monthlyEmiAmount: (m['monthlyEmiAmount'] as num?)?.toDouble(),
      totalInstallments: m['totalInstallments'] as int?,
      paidInstallments: m['paidInstallments'] as int? ?? 0,
      installments: installments,
      principalAmount: (m['principalAmount'] as num?)?.toDouble(),
      interestRatePerHundred:
          (m['interestRatePerHundred'] as num?)?.toDouble(),
      financeTenureMonths: m['financeTenureMonths'] as int?,
      financeRepaymentStyle:
          parseFinanceRepaymentStyle(m['financeRepaymentStyle'] as String?),
      financeInstallments: financeInstallments,
      date: DateTime.parse(m['date'] as String),
      note: m['note'] as String?,
    );
    return _migrateRecordIfNeeded(record);
  }

  LendRecord _migrateRecordIfNeeded(LendRecord record) {
    if (record.isEmi &&
        record.installments.isEmpty &&
        record.monthlyEmiAmount != null &&
        record.totalInstallments != null &&
        record.totalInstallments! > 0) {
      final schedule = buildEmiScheduleWithLegacyPaid(
        startDate: record.date,
        monthlyEmi: record.monthlyEmiAmount!,
        count: record.totalInstallments!,
        legacyPaidAmount: record.paidAmount,
      );
      return LendRecord.withSyncedEmiTotals(
        record.copyWith(installments: schedule),
      );
    }

    if (record.isFinance &&
        record.financeInstallments.isEmpty &&
        record.principalAmount != null &&
        record.interestRatePerHundred != null &&
        record.financeTenureMonths != null &&
        record.financeTenureMonths! > 0 &&
        record.financeRepaymentStyle != null) {
      final schedule = buildFinanceSchedule(
        principalAmount: record.principalAmount!,
        ratePerHundredPerMonth: record.interestRatePerHundred!,
        tenureMonths: record.financeTenureMonths!,
        style: record.financeRepaymentStyle!,
        startDate: record.date,
      );
      return LendRecord.withSyncedFinanceTotals(
        record.copyWith(financeInstallments: schedule),
      );
    }

    return record;
  }

  Map<String, dynamic> _toMap(LendRecord record) => lendRecordToMap(
        uuid: record.uuid,
        personName: record.personName,
        totalAmount: record.totalAmount,
        paidAmount: record.paidAmount,
        direction: record.direction,
        status: record.status,
        date: record.date,
        kind: record.kind,
        itemName: record.itemName,
        monthlyEmiAmount: record.monthlyEmiAmount,
        totalInstallments: record.totalInstallments,
        paidInstallments: record.paidInstallments,
        installments: record.installments,
        principalAmount: record.principalAmount,
        interestRatePerHundred: record.interestRatePerHundred,
        financeTenureMonths: record.financeTenureMonths,
        financeRepaymentStyle: record.financeRepaymentStyle,
        financeInstallments: record.financeInstallments,
        note: record.note,
      );
}
