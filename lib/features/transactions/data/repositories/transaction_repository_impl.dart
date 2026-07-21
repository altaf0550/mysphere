import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/transactions/data/models/transaction_model.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/domain/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl();

  Box<Map> get _box => HiveBoxes.transactionsBox;

  @override
  Future<Result<List<Transaction>>> getAll() async {
    try {
      return Right(_allSorted());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<Transaction>>> getByMonth(DateTime month) async {
    try {
      final start = DateTime(month.year, month.month);
      final end = DateTime(month.year, month.month + 1);
      final list = _allSorted().where((t) {
        return !t.date.isBefore(start) && t.date.isBefore(end);
      }).toList();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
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
      );
      await _box.put(transaction.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<Transaction>> update(Transaction transaction) async {
    try {
      if (!_box.containsKey(transaction.uuid)) {
        return const Left(NotFoundFailure());
      }
      final map = transactionToMap(
        uuid: transaction.uuid,
        title: transaction.title,
        amount: transaction.amount,
        type: transaction.type,
        categoryId: transaction.categoryId,
        date: transaction.date,
        note: transaction.note,
        paymentMethod: transaction.paymentMethod,
      );
      await _box.put(transaction.uuid, map);
      return Right(_fromMap(map));
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> delete(String uuid) async {
    try {
      await _box.delete(uuid);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Stream<List<Transaction>> watchAll() async* {
    yield _allSorted();
    await for (final _ in _box.watch()) {
      yield _allSorted();
    }
  }

  List<Transaction> _allSorted() {
    return _box.values
        .map((m) => _fromMap(Map<String, dynamic>.from(m)))
        .toList()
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
      );
}
