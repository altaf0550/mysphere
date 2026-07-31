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

  Stream<BudgetSavings> watchSavings();
  Future<Result<BudgetSavings>> getSavings();

  Stream<BudgetMonth?> watchMonth(String monthKey);
  Future<Result<BudgetMonth?>> getMonth(String monthKey);
  Future<Result<BudgetMonth>> upsertMonth(BudgetMonth month);

  Future<Result<List<BudgetMonth>>> getAllMonths();

  /// Persist this month's salary split. Does NOT touch savings.
  Future<Result<BudgetMonth>> allocateMonth({
    required BudgetMonth month,
  });

  /// Reverse a closed month so allocations can be edited again.
  Future<Result<BudgetMonth>> reopenMonth(BudgetMonth month);

  /// Close month: unused envelopes (+ unassigned salary) → savings;
  /// overspend ← savings.
  Future<Result<BudgetMonth>> closeMonth({
    required BudgetMonth month,
    required Map<String, double> spentByCategory,
  });

  /// Rebuild savings from closed months only and reopen any month that
  /// is still the current/future calendar month.
  Future<Result<BudgetSavings>> normalizeSavingsLedger();
}

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  })  : _auth = auth,
        _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const _savingsDocId = 'buffer';

  DocumentReference<Map<String, dynamic>>? get _userDocOrNull {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> get _userDoc {
    final doc = _userDocOrNull;
    if (doc == null) throw const CacheFailure('User not signed in.');
    return doc;
  }

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _userDoc.collection('category_budgets');

  CollectionReference<Map<String, dynamic>> get _months =>
      _userDoc.collection('budget_months');

  DocumentReference<Map<String, dynamic>> get _savingsDoc =>
      _userDoc.collection('budget_savings').doc(_savingsDocId);

  CollectionReference<Map<String, dynamic>>? get _budgetsOrNull {
    final user = _userDocOrNull;
    if (user == null) return null;
    return user.collection('category_budgets');
  }

  @override
  Future<Result<List<CategoryBudget>>> getAll() async {
    try {
      final snap = await _budgets.get();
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
      await _budgets.doc(value.categoryId).set(value.toMap());
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> delete(String categoryId) async {
    try {
      await _budgets.doc(categoryId).delete();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Stream<List<CategoryBudget>> watchAll() async* {
    final col = _budgetsOrNull;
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

  @override
  Stream<BudgetSavings> watchSavings() async* {
    final user = _userDocOrNull;
    if (user == null) {
      yield BudgetSavings.empty();
      return;
    }
    yield* user
        .collection('budget_savings')
        .doc(_savingsDocId)
        .snapshots()
        .map((snap) => BudgetSavings.fromMap(snap.data()));
  }

  @override
  Future<Result<BudgetSavings>> getSavings() async {
    try {
      final snap = await _savingsDoc.get();
      return Right(BudgetSavings.fromMap(snap.data()));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Stream<BudgetMonth?> watchMonth(String monthKey) async* {
    final user = _userDocOrNull;
    if (user == null) {
      yield null;
      return;
    }
    yield* user.collection('budget_months').doc(monthKey).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return BudgetMonth.fromMap(snap.data()!);
    });
  }

  @override
  Future<Result<BudgetMonth?>> getMonth(String monthKey) async {
    try {
      final snap = await _months.doc(monthKey).get();
      if (!snap.exists || snap.data() == null) return const Right(null);
      return Right(BudgetMonth.fromMap(snap.data()!));
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<BudgetMonth>> upsertMonth(BudgetMonth month) async {
    try {
      final value = month.copyWith(updatedAt: DateTime.now());
      await _months.doc(value.monthKey).set(value.toMap());
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<List<BudgetMonth>>> getAllMonths() async {
    try {
      final snap = await _months.get();
      final list = snap.docs
          .map((d) => BudgetMonth.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.monthKey.compareTo(b.monthKey));
      return Right(list);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<BudgetMonth>> allocateMonth({
    required BudgetMonth month,
  }) async {
    try {
      final now = DateTime.now();
      late BudgetMonth value;
      await _firestore.runTransaction((tx) async {
        final monthSnap = await tx.get(_months.doc(month.monthKey));
        final previous = monthSnap.exists && monthSnap.data() != null
            ? BudgetMonth.fromMap(monthSnap.data()!)
            : null;
        if (previous?.closed == true) {
          throw const CacheFailure(
            'This month is already settled. Edit will reopen it first.',
          );
        }

        // Salary plan only — savings changes solely when a past month settles.
        value = month.copyWith(
          closed: false,
          clearClosedAt: true,
          updatedAt: now,
          unallocatedToSavings: 0,
          spareToSavings: 0,
          overspendFromSavings: 0,
        );
        tx.set(_months.doc(value.monthKey), value.toMap());
      });
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<BudgetMonth>> reopenMonth(BudgetMonth month) async {
    try {
      if (!month.closed) return Right(month);
      final now = DateTime.now();
      late BudgetMonth reopened;

      await _firestore.runTransaction((tx) async {
        final monthSnap = await tx.get(_months.doc(month.monthKey));
        final existing = monthSnap.exists && monthSnap.data() != null
            ? BudgetMonth.fromMap(monthSnap.data()!)
            : month;
        if (!existing.closed) {
          reopened = existing;
          return;
        }

        final savingsSnap = await tx.get(_savingsDoc);
        final current = BudgetSavings.fromMap(savingsSnap.data());
        // Undo close settlement: remove spare that was added, restore overspend that was taken.
        final restored =
            current.balance - existing.spareToSavings + existing.overspendFromSavings;
        final safe = restored < 0 ? 0.0 : restored;

        reopened = existing.copyWith(
          closed: false,
          clearClosedAt: true,
          updatedAt: now,
          spareToSavings: 0,
          overspendFromSavings: 0,
        );

        tx.set(_months.doc(reopened.monthKey), reopened.toMap());
        tx.set(
          _savingsDoc,
          BudgetSavings(balance: safe, updatedAt: now).toMap(),
        );
      });

      return Right(reopened);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<BudgetMonth>> closeMonth({
    required BudgetMonth month,
    required Map<String, double> spentByCategory,
  }) async {
    try {
      if (month.closed) return Right(month);
      final now = DateTime.now();

      late BudgetMonth closed;
      await _firestore.runTransaction((tx) async {
        final monthSnap = await tx.get(_months.doc(month.monthKey));
        final existing = monthSnap.exists && monthSnap.data() != null
            ? BudgetMonth.fromMap(monthSnap.data()!)
            : month;
        if (existing.closed) {
          closed = existing;
          return;
        }

        final savingsSnap = await tx.get(_savingsDoc);
        final current = BudgetSavings.fromMap(savingsSnap.data());
        final settlement = settleBudgetMonth(
          allocations: existing.allocations,
          spentByCategory: spentByCategory,
          savingsBalance: current.balance,
          salaryAmount: existing.salaryAmount,
        );

        closed = existing.copyWith(
          closed: true,
          closedAt: now,
          updatedAt: now,
          spareToSavings: settlement.spare,
          overspendFromSavings: settlement.coveredFromSavings,
        );

        tx.set(_months.doc(closed.monthKey), closed.toMap());
        tx.set(
          _savingsDoc,
          BudgetSavings(
            balance: settlement.savingsAfter,
            updatedAt: now,
          ).toMap(),
        );
      });

      return Right(closed);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<BudgetSavings>> normalizeSavingsLedger() async {
    try {
      final now = DateTime.now();
      final currentStart = DateTime(now.year, now.month);
      final monthsSnap = await _months.get();
      final months = monthsSnap.docs
          .map((d) => BudgetMonth.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.monthKey.compareTo(b.monthKey));

      // Reopen current/future months that were settled too early.
      for (final month in months) {
        if (!month.closed) continue;
        final monthDate = budgetMonthFromKey(month.monthKey);
        if (!monthDate.isBefore(currentStart)) {
          final reopen = await reopenMonth(month);
          if (reopen.isLeft()) {
            return Left(
              reopen.fold(
                (l) => l,
                (_) => const CacheFailure('Could not reopen month.'),
              ),
            );
          }
        }
      }

      final refreshedSnap = await _months.get();
      final refreshed = refreshedSnap.docs
          .map((d) => BudgetMonth.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.monthKey.compareTo(b.monthKey));

      // Rebuild savings only from months that truly settled in the past.
      var balance = 0.0;
      final batch = _firestore.batch();
      for (final month in refreshed) {
        if (month.closed) {
          balance += month.spareToSavings;
          balance -= month.overspendFromSavings;
          if (balance < 0) balance = 0;
        } else if (month.unallocatedToSavings != 0) {
          // Clear legacy "unallocated went to savings on allocate" field.
          batch.set(
            _months.doc(month.monthKey),
            month.copyWith(unallocatedToSavings: 0, updatedAt: now).toMap(),
          );
        }
      }

      final savings = BudgetSavings(balance: balance, updatedAt: now);
      batch.set(_savingsDoc, savings.toMap());
      await batch.commit();
      return Right(savings);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }
}
