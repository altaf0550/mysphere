import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';

abstract class BudgetRepository {
  Future<Result<List<CategoryBudget>>> getAll();
  Future<Result<CategoryBudget>> upsert(CategoryBudget budget);
  Future<Result<void>> delete(String categoryId);
  Stream<List<CategoryBudget>> watchAll();
}

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  })  : _auth = auth,
        _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>>? get _collectionOrNull {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('category_budgets');
  }

  CollectionReference<Map<String, dynamic>> get _collection {
    final col = _collectionOrNull;
    if (col == null) throw const CacheFailure('User not signed in.');
    return col;
  }

  @override
  Future<Result<List<CategoryBudget>>> getAll() async {
    try {
      final snap = await _collection.get();
      return Right(
        snap.docs.map((d) => CategoryBudget.fromMap(d.data())).toList(),
      );
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<CategoryBudget>> upsert(CategoryBudget budget) async {
    try {
      final value = budget.copyWith(updatedAt: DateTime.now());
      await _collection.doc(value.categoryId).set(value.toMap());
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> delete(String categoryId) async {
    try {
      await _collection.doc(categoryId).delete();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Stream<List<CategoryBudget>> watchAll() async* {
    final col = _collectionOrNull;
    if (col == null) {
      yield const [];
      return;
    }
    yield* col.snapshots().map(
          (snap) => snap.docs
              .map((d) => CategoryBudget.fromMap(d.data()))
              .toList(),
        );
  }
}
