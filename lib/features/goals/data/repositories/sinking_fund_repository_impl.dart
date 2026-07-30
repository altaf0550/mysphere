import 'package:fpdart/fpdart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  SinkingFundRepositoryImpl({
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
    return _firestore.collection('users').doc(uid).collection('sinking_funds');
  }

  @override
  Future<Result<List<SinkingFund>>> getAll() async {
    try {
      await _migrateLocalIfNeeded();
      final snap = await _collection.get();
      return Right(_fromDocs(snap.docs));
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
      await _collection.doc(fund.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<SinkingFund>> update(SinkingFund fund) async {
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
      await _collection.doc(fund.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await _collection.doc(uuid).delete();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<List<SinkingFund>> watchAll() async* {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      yield const [];
      return;
    }
    await _migrateLocalIfNeeded();
    yield* _collection.snapshots().map((snap) => _fromDocs(snap.docs));
  }

  Future<void> _migrateLocalIfNeeded() async {
    if (_didAttemptMigration || _auth.currentUser == null) return;
    _didAttemptMigration = true;

    final remote = await _collection.limit(1).get();
    if (remote.docs.isNotEmpty || HiveBoxes.sinkingFundsBox.isEmpty) return;

    final batch = _firestore.batch();
    for (final entry in HiveBoxes.sinkingFundsBox.toMap().entries) {
      batch.set(
        _collection.doc(entry.key as String),
        Map<String, dynamic>.from(entry.value),
      );
    }
    await batch.commit();
  }

  List<SinkingFund> _fromDocs(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) =>
      docs.map((doc) => _fromMap(doc.data())).toList();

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
