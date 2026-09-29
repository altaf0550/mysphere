import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

abstract class CreditCardRepository {
  Stream<List<CreditCard>> watchCards();
  Stream<List<CreditLimitGroup>> watchGroups();
  Stream<List<CreditCardActivity>> watchActivities({String? cardId});

  Future<Result<List<CreditCard>>> getCards();
  Future<Result<CreditCard>> upsertCard(CreditCard card);
  Future<Result<void>> deleteCard(String uuid);

  Future<Result<CreditLimitGroup>> upsertGroup(CreditLimitGroup group);
  Future<Result<void>> deleteGroup(String uuid);

  Future<Result<CreditCardActivity>> addActivity(CreditCardActivity activity);

  /// Updates activity fields only. Does not change card outstanding.
  Future<Result<CreditCardActivity>> updateActivity(
    CreditCardActivity activity,
  );
  Future<Result<void>> deleteActivity(String uuid);
}

class CreditCardRepositoryImpl implements CreditCardRepository {
  CreditCardRepositoryImpl({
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

  CollectionReference<Map<String, dynamic>> get _cards =>
      _userDoc.collection('credit_cards');

  CollectionReference<Map<String, dynamic>> get _groups =>
      _userDoc.collection('credit_limit_groups');

  CollectionReference<Map<String, dynamic>> get _activities =>
      _userDoc.collection('credit_card_activities');

  @override
  Stream<List<CreditCard>> watchCards() async* {
    final user = _userDocOrNull;
    if (user == null) {
      yield const [];
      return;
    }
    yield* user
        .collection('credit_cards')
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CreditCard.fromMap(d.data())).toList()
                ..sort((a, b) => a.bankName.compareTo(b.bankName)),
        );
  }

  @override
  Stream<List<CreditLimitGroup>> watchGroups() async* {
    final user = _userDocOrNull;
    if (user == null) {
      yield const [];
      return;
    }
    yield* user
        .collection('credit_limit_groups')
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CreditLimitGroup.fromMap(d.data())).toList(),
        );
  }

  @override
  Stream<List<CreditCardActivity>> watchActivities({String? cardId}) async* {
    final user = _userDocOrNull;
    if (user == null) {
      yield const [];
      return;
    }
    final col = user.collection('credit_card_activities');
    final stream = cardId == null
        ? col.snapshots()
        : col.where('cardId', isEqualTo: cardId).snapshots();
    yield* stream.map((snap) {
      final list =
          snap.docs.map((d) => CreditCardActivity.fromMap(d.data())).toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  @override
  Future<Result<List<CreditCard>>> getCards() async {
    try {
      final snap = await _cards.get();
      return Right(snap.docs.map((d) => CreditCard.fromMap(d.data())).toList());
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<CreditCard>> upsertCard(CreditCard card) async {
    try {
      final value = card.copyWith(updatedAt: DateTime.now());
      await _cards.doc(value.uuid).set(value.toMap());
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> deleteCard(String uuid) async {
    try {
      final batch = _firestore.batch();
      batch.delete(_cards.doc(uuid));
      final acts = await _activities.where('cardId', isEqualTo: uuid).get();
      for (final doc in acts.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<CreditLimitGroup>> upsertGroup(CreditLimitGroup group) async {
    try {
      final value = group.copyWith(updatedAt: DateTime.now());
      await _groups.doc(value.uuid).set(value.toMap());
      return Right(value);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> deleteGroup(String uuid) async {
    try {
      final batch = _firestore.batch();
      batch.delete(_groups.doc(uuid));
      final linked = await _cards.where('limitGroupId', isEqualTo: uuid).get();
      for (final doc in linked.docs) {
        final data = Map<String, dynamic>.from(doc.data())
          ..remove('limitGroupId');
        batch.set(doc.reference, data);
      }
      await batch.commit();
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<CreditCardActivity>> addActivity(
    CreditCardActivity activity,
  ) async {
    try {
      await _firestore.runTransaction((tx) async {
        final cardRef = _cards.doc(activity.cardId);
        final cardSnap = await tx.get(cardRef);
        if (!cardSnap.exists || cardSnap.data() == null) {
          throw const NotFoundFailure('Card not found.');
        }
        final card = CreditCard.fromMap(cardSnap.data()!);
        final nextOutstanding =
            (card.outstandingBalance + activity.outstandingDelta).clamp(
              0.0,
              double.infinity,
            );

        var nextDue = card.statementDueAmount;
        if (activity.type == CreditCardActivityType.payment &&
            activity.affectsStatementDue) {
          nextDue = (nextDue - activity.amount).clamp(0.0, double.infinity);
        }

        tx.set(_activities.doc(activity.uuid), activity.toMap());
        tx.set(
          cardRef,
          card
              .copyWith(
                outstandingBalance: nextOutstanding,
                statementDueAmount: nextDue,
                updatedAt: DateTime.now(),
              )
              .toMap(),
        );
      });
      return Right(activity);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<CreditCardActivity>> updateActivity(
    CreditCardActivity activity,
  ) async {
    try {
      await _activities.doc(activity.uuid).set(activity.toMap());
      return Right(activity);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }

  @override
  Future<Result<void>> deleteActivity(String uuid) async {
    try {
      await _firestore.runTransaction((tx) async {
        final actRef = _activities.doc(uuid);
        final actSnap = await tx.get(actRef);
        if (!actSnap.exists || actSnap.data() == null) {
          throw const NotFoundFailure('Activity not found.');
        }
        final activity = CreditCardActivity.fromMap(actSnap.data()!);
        final cardRef = _cards.doc(activity.cardId);
        final cardSnap = await tx.get(cardRef);
        if (cardSnap.exists && cardSnap.data() != null) {
          final card = CreditCard.fromMap(cardSnap.data()!);
          final nextOutstanding =
              (card.outstandingBalance - activity.outstandingDelta).clamp(
                0.0,
                double.infinity,
              );
          var nextDue = card.statementDueAmount;
          if (activity.type == CreditCardActivityType.payment &&
              activity.affectsStatementDue) {
            nextDue = nextDue + activity.amount;
          }
          tx.set(
            cardRef,
            card
                .copyWith(
                  outstandingBalance: nextOutstanding,
                  statementDueAmount: nextDue,
                  updatedAt: DateTime.now(),
                )
                .toMap(),
          );
        }
        tx.delete(actRef);
      });
      return const Right(null);
    } catch (e) {
      return Left(failureFrom(e));
    }
  }
}
