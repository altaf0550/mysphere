import 'package:cloud_firestore/cloud_firestore.dart';

/// Inclusive start / exclusive end for ISO-8601 `date` fields.
///
/// Stored values use [DateTime.toIso8601String], which sorts lexicographically
/// for the same calendar month.
(String startIso, String endIso) firestoreMonthIsoBounds(DateTime month) {
  final start = DateTime(month.year, month.month);
  final end = DateTime(month.year, month.month + 1);
  return (start.toIso8601String(), end.toIso8601String());
}

Query<Map<String, dynamic>> firestoreMonthDateQuery(
  CollectionReference<Map<String, dynamic>> collection,
  DateTime month, {
  String field = 'date',
}) {
  final (startIso, endIso) = firestoreMonthIsoBounds(month);
  return collection
      .where(field, isGreaterThanOrEqualTo: startIso)
      .where(field, isLessThan: endIso);
}
