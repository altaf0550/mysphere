import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

abstract class TransactionRepository {
  Future<Result<List<Transaction>>> getAll();
  Future<Result<List<Transaction>>> getByMonth(DateTime month);
  Future<Result<Transaction>> add(Transaction transaction);
  Future<Result<Transaction>> update(Transaction transaction);
  Future<Result<void>> delete(String uuid);
  Stream<List<Transaction>> watchAll();
}
