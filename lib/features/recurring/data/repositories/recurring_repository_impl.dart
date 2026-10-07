import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/recurring/domain/repositories/recurring_repository.dart';

class RecurringRepositoryImpl implements RecurringRepository {
  RecurringRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) : _auth = auth,
       _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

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

  CollectionReference<Map<String, dynamic>> get _templates =>
      _userDoc.collection('recurring_templates');

  CollectionReference<Map<String, dynamic>> get _occurrences =>
      _userDoc.collection('recurring_occurrences');

  CollectionReference<Map<String, dynamic>>? get _templatesOrNull {
    final user = _userDocOrNull;
    if (user == null) return null;
    return user.collection('recurring_templates');
  }

  CollectionReference<Map<String, dynamic>>? get _occurrencesOrNull {
    final user = _userDocOrNull;
    if (user == null) return null;
    return user.collection('recurring_occurrences');
  }

  @override
  Future<Result<List<RecurringTemplate>>> getAll() async {
    try {
      final snap = await _templates.get();
      final list = snap.docs
          .map((d) => RecurringTemplate.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      return Right(list);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<RecurringTemplate>> upsert(RecurringTemplate template) async {
    try {
      await _templates.doc(template.uuid).set(template.toMap());
      return Right(template);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await _templates.doc(uuid).delete();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Stream<List<RecurringTemplate>> watchAll() async* {
    final col = _templatesOrNull;
    if (col == null) {
      yield const [];
      return;
    }
    yield* col.snapshots().map((snap) {
      return snap.docs
          .map((d) => RecurringTemplate.fromMap(d.data()))
          .toList()
        ..sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    });
  }

  @override
  Stream<List<RecurringOccurrence>> watchOccurrencesForMonth(
    String monthKey,
  ) async* {
    final col = _occurrencesOrNull;
    if (col == null) {
      yield const [];
      return;
    }
    yield* col
        .where('monthKey', isEqualTo: monthKey)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RecurringOccurrence.fromMap(d.data()))
              .toList(),
        );
  }

  @override
  Future<Result<List<RecurringOccurrence>>> getOccurrencesForMonth(
    String monthKey,
  ) async {
    try {
      final snap = await _occurrences.where('monthKey', isEqualTo: monthKey).get();
      return Right(
        snap.docs.map((d) => RecurringOccurrence.fromMap(d.data())).toList(),
      );
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<RecurringOccurrence>> upsertOccurrence(
    RecurringOccurrence occurrence,
  ) async {
    try {
      await _occurrences.doc(occurrence.docId).set(occurrence.toMap());
      return Right(occurrence);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> deleteOccurrence(String docId) async {
    try {
      await _occurrences.doc(docId).delete();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }
}
