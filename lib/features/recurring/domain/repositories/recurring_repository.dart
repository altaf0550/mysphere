import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';

abstract class RecurringRepository {
  Future<Result<List<RecurringTemplate>>> getAll();
  Future<Result<RecurringTemplate>> upsert(RecurringTemplate template);
  Future<Result<void>> delete(String uuid);
  Stream<List<RecurringTemplate>> watchAll();

  Stream<List<RecurringOccurrence>> watchOccurrencesForMonth(String monthKey);
  Future<Result<List<RecurringOccurrence>>> getOccurrencesForMonth(
    String monthKey,
  );
  Future<Result<RecurringOccurrence>> upsertOccurrence(
    RecurringOccurrence occurrence,
  );
  Future<Result<void>> deleteOccurrence(String docId);
}
