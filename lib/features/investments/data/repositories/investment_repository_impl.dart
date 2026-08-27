import 'package:fpdart/fpdart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  InvestmentRepositoryImpl({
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
    return _firestore.collection('users').doc(uid).collection('investments');
  }

  @override
  Future<Result<List<Investment>>> getAll() async {
    try {
      await _migrateLocalIfNeeded();
      final snap = await _collection.get();
      final list = await _fromDocsSynced(snap.docs);
      return Right(list);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<Investment>> add(Investment investment) async {
    try {
      final map = _toMap(investment);
      await _collection.doc(investment.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<Investment>> update(Investment investment) async {
    try {
      final map = _toMap(investment);
      await _collection.doc(investment.uuid).set(map);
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
  Stream<List<Investment>> watchAll() async* {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      yield const [];
      return;
    }
    try {
      await _migrateLocalIfNeeded();
    } catch (_) {}
    await for (final snap in _collection.snapshots()) {
      yield await _fromDocsSynced(snap.docs);
    }
  }

  Future<void> _migrateLocalIfNeeded() async {
    if (_didAttemptMigration || _auth.currentUser == null) return;
    _didAttemptMigration = true;

    final remote = await _collection.limit(1).get();
    if (remote.docs.isNotEmpty || HiveBoxes.investmentsBox.isEmpty) return;

    final batch = _firestore.batch();
    for (final entry in HiveBoxes.investmentsBox.toMap().entries) {
      batch.set(
        _collection.doc(entry.key as String),
        Map<String, dynamic>.from(entry.value),
      );
    }
    await batch.commit();
  }

  Future<List<Investment>> _fromDocsSynced(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final list = <Investment>[];
    for (final doc in docs) {
      final raw = _fromMap(doc.data());
      final synced = raw.syncedSipTotals();
      if (synced.investedAmount != raw.investedAmount) {
        try {
          await _collection.doc(synced.uuid).set(_toMap(synced));
        } catch (_) {}
      }
      list.add(synced);
    }
    list.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    return list;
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
        sipPayDay: parseSipPayDay(m),
        currentSipAmount: (m['currentSipAmount'] as num?)?.toDouble(),
        sipStatus: parseSipStatus(m['sipStatus'] as String?),
        sipPayments: parseSipPayments(m['sipPayments']),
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
        sipPayDay: investment.sipPayDay,
        currentSipAmount: investment.currentSipAmount,
        sipStatus: investment.sipStatus,
        sipPayments: investment.sipPayments,
      );
}
