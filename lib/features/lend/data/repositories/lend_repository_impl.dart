import 'package:fpdart/fpdart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  LendRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  })  : _auth = auth,
        _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  bool _didAttemptMigration = false;

  CollectionReference<Map<String, dynamic>> get _collection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const CacheFailure('User not signed in.');
    }
    return _firestore.collection('users').doc(uid).collection('lend_records');
  }

  @override
  Future<Result<List<LendRecord>>> getAll() async {
    try {
      await _migrateLocalIfNeeded();
      final snap = await _collection.get();
      return Right(_fromDocs(snap.docs));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<LendRecord>> add(LendRecord record) async {
    try {
      final map = _toMap(record);
      await _collection.doc(record.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<LendRecord>> update(LendRecord record) async {
    try {
      final map = _toMap(record);
      await _collection.doc(record.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await _collection.doc(uuid).delete();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Stream<List<LendRecord>> watchAll() async* {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      yield const [];
      return;
    }
    try {
      await _migrateLocalIfNeeded();
    } catch (_) {}
    yield* _collection.snapshots().map((snap) => _fromDocs(snap.docs));
  }

  Future<void> _migrateLocalIfNeeded() async {
    if (_didAttemptMigration || _auth.currentUser == null) return;
    _didAttemptMigration = true;

    final remote = await _collection.limit(1).get();
    if (remote.docs.isNotEmpty || HiveBoxes.lendRecordsBox.isEmpty) return;

    final batch = _firestore.batch();
    for (final entry in HiveBoxes.lendRecordsBox.toMap().entries) {
      batch.set(
        _collection.doc(entry.key as String),
        Map<String, dynamic>.from(entry.value),
      );
    }
    await batch.commit();
  }

  List<LendRecord> _fromDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs
        .map((doc) => _fromMap(doc.data()))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  LendRecord _fromMap(Map<String, dynamic> m) {
    final installments = parseInstallments(m['installments']);
    final financeInstallments = parseFinanceInstallments(m['financeInstallments']);
    final financePayments = parseFinancePayments(m['financePayments']);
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
      financePayments: financePayments,
      date: DateTime.parse(m['date'] as String),
      note: m['note'] as String?,
      dueDate: m['dueDate'] != null ? DateTime.parse(m['dueDate'] as String) : null,
      contactPhone: m['contactPhone'] as String?,
      creditCardId: m['creditCardId'] as String?,
      linkedBorrowedRecordId: m['linkedBorrowedRecordId'] as String?,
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

    if (record.usesReducingBalance) {
      return LendRecord.withSyncedFinanceTotals(record);
    }

    if (record.isFinance &&
        record.financeInstallments.isEmpty &&
        !record.usesReducingBalance &&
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
        financePayments: record.financePayments,
        note: record.note,
        dueDate: record.dueDate,
        contactPhone: record.contactPhone,
        creditCardId: record.creditCardId,
        linkedBorrowedRecordId: record.linkedBorrowedRecordId,
      );
}
