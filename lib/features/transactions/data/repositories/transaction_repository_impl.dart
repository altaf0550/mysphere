import 'package:fpdart/fpdart.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/data/firestore_month_query.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/transactions/data/models/transaction_model.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/domain/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) : _auth = auth,
       _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  bool _didAttemptMigration = false;

  CollectionReference<Map<String, dynamic>> get _collection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const CacheFailure('User not signed in.');
    }
    return _firestore.collection('users').doc(uid).collection('transactions');
  }

  @override
  Future<Result<List<Transaction>>> getAll() async {
    try {
      await _migrateLocalIfNeeded();
      final snap = await _collection.get();
      return Right(_sortedFromDocs(snap.docs));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<List<Transaction>>> getByMonth(DateTime month) async {
    try {
      await _migrateLocalIfNeeded();
      final snap = await firestoreMonthDateQuery(_collection, month).get();
      return Right(_sortedFromDocs(snap.docs));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<Transaction>> add(Transaction transaction) async {
    try {
      final map = transactionToMap(
        uuid: transaction.uuid,
        title: transaction.title,
        amount: transaction.amount,
        type: transaction.type,
        categoryId: transaction.categoryId,
        date: transaction.date,
        note: transaction.note,
        paymentMethod: transaction.paymentMethod,
        creditCardId: transaction.creditCardId,
        lendRecordId: transaction.lendRecordId,
        investmentId: transaction.investmentId,
        spendFrom: transaction.spendFrom,
        savingsHoldingId: transaction.savingsHoldingId,
        recurringTemplateId: transaction.recurringTemplateId,
      );
      await _collection.doc(transaction.uuid).set(map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<Transaction>> update(Transaction transaction) async {
    try {
      final map = transactionToMap(
        uuid: transaction.uuid,
        title: transaction.title,
        amount: transaction.amount,
        type: transaction.type,
        categoryId: transaction.categoryId,
        date: transaction.date,
        note: transaction.note,
        paymentMethod: transaction.paymentMethod,
        creditCardId: transaction.creditCardId,
        lendRecordId: transaction.lendRecordId,
        investmentId: transaction.investmentId,
        spendFrom: transaction.spendFrom,
        savingsHoldingId: transaction.savingsHoldingId,
        recurringTemplateId: transaction.recurringTemplateId,
      );
      await _collection.doc(transaction.uuid).set(map);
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
  Stream<List<Transaction>> watchAll() async* {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      yield const [];
      return;
    }
    await _migrateLocalIfNeeded();
    yield* _collection.snapshots().map((snap) => _sortedFromDocs(snap.docs));
  }

  Future<void> _migrateLocalIfNeeded() async {
    if (_didAttemptMigration || _auth.currentUser == null) return;
    _didAttemptMigration = true;

    final remote = await _collection.limit(1).get();
    if (remote.docs.isNotEmpty || HiveBoxes.transactionsBox.isEmpty) return;

    final batch = _firestore.batch();
    for (final entry in HiveBoxes.transactionsBox.toMap().entries) {
      batch.set(
        _collection.doc(entry.key as String),
        Map<String, dynamic>.from(entry.value),
      );
    }
    await batch.commit();
  }

  List<Transaction> _sortedFromDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs.map((doc) => _fromMap(doc.data())).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Transaction _fromMap(Map<String, dynamic> m) => Transaction(
    uuid: m['uuid'] as String,
    title: m['title'] as String,
    amount: (m['amount'] as num).toDouble(),
    type: parseTransactionType(m['type'] as String),
    categoryId: m['categoryId'] as String,
    date: DateTime.parse(m['date'] as String),
    note: m['note'] as String?,
    paymentMethod: parsePaymentMethod(
      m['paymentMethod'] as String? ?? PaymentMethod.cash.name,
    ),
    creditCardId: m['creditCardId'] as String?,
    lendRecordId: m['lendRecordId'] as String?,
    investmentId: m['investmentId'] as String?,
    spendFrom: parseSpendFrom(m['spendFrom'] as String?),
    savingsHoldingId: m['savingsHoldingId'] as String?,
    recurringTemplateId: m['recurringTemplateId'] as String?,
  );
}
