import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

/// Statement cycle a Pay bill covers.
///
/// [start] is the day after the previous statement close. [end] is that
/// cycle's bill due date. Both are inclusive. An EMI due on the due date
/// belongs to this bill; an EMI due on the previous close does not.
class StatementCycle {
  const StatementCycle({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool contains(DateTime due) {
    final day = DateTime(due.year, due.month, due.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
}

/// One borrowed card-EMI installment that can sit inside a statement.
class CardEmiSlice {
  const CardEmiSlice({
    required this.recordId,
    required this.number,
    required this.dueDate,
    required this.balance,
    required this.passThrough,
  });

  final String recordId;
  final int number;
  final DateTime dueDate;

  /// Still unpaid. Already-paid installments are not settled again.
  final double balance;

  /// Someone else's money covers this slice of the card.
  final bool passThrough;
}

/// Portion of a statement payment applied to one installment.
///
/// This is a schedule mark only. It is not a second card payment.
class SettledStatementEmi {
  const SettledStatementEmi({
    required this.recordId,
    required this.number,
    required this.amount,
    required this.passThrough,
  });

  final String recordId;
  final int number;
  final double amount;
  final bool passThrough;
}

class StatementEmiSettlement {
  const StatementEmiSettlement({
    required this.cycle,
    required this.settled,
    required this.salaryAmount,
  });

  final StatementCycle cycle;
  final List<SettledStatementEmi> settled;

  /// User's own cash-out. Pass-through in this payment is excluded.
  final double salaryAmount;

  double get passThroughAmount => settled
      .where((slice) => slice.passThrough)
      .fold(0.0, (sum, slice) => sum + slice.amount);

  double get ownEmiAmount => settled
      .where((slice) => !slice.passThrough)
      .fold(0.0, (sum, slice) => sum + slice.amount);

  List<int> numbersFor(String recordId) {
    return [
      for (final slice in settled)
        if (slice.recordId == recordId) slice.number,
    ];
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Cycle of the latest statement that has already closed on [asOf].
///
/// Close day is [statementDay] on or before [asOf]. The bill for that close
/// is due on [dueDay] on or after the close (next month when the due day
/// falls before the statement day).
StatementCycle statementCycleAsOf({
  required int statementDay,
  required int dueDay,
  required DateTime asOf,
}) {
  final stmt = statementDay.clamp(1, 28);
  final due = dueDay.clamp(1, 28);
  final paid = _dateOnly(asOf);

  var close = DateTime(paid.year, paid.month, stmt);
  if (close.isAfter(paid)) {
    close = DateTime(paid.year, paid.month - 1, stmt);
  }

  var billDue = DateTime(close.year, close.month, due);
  if (billDue.isBefore(close)) {
    billDue = DateTime(close.year, close.month + 1, due);
  }

  final previousClose = DateTime(close.year, close.month - 1, stmt);
  final start = _dateOnly(previousClose.add(const Duration(days: 1)));
  return StatementCycle(start: start, end: _dateOnly(billDue));
}

/// Which card EMIs a statement payment settles, and how much of [paymentAmount]
/// is the user's salary expense.
///
/// Installments are taken in due-date order, fully, while the payment still
/// covers each remaining balance. A short payment settles a prefix and can
/// leave the last one partial. Pass-through amounts settled here are left out
/// of [StatementEmiSettlement.salaryAmount]. The user's own EMI stays inside
/// that salary figure because it is part of the one bill.
StatementEmiSettlement settleStatementEmis({
  required int statementDay,
  required int dueDay,
  required DateTime paidOn,
  required double paymentAmount,
  required List<CardEmiSlice> installments,
}) {
  final cycle = statementCycleAsOf(
    statementDay: statementDay,
    dueDay: dueDay,
    asOf: paidOn,
  );
  final inCycle =
      installments
          .where((emi) => emi.balance > 0.005 && cycle.contains(emi.dueDate))
          .toList()
        ..sort((a, b) {
          final byDate = _dateOnly(a.dueDate).compareTo(_dateOnly(b.dueDate));
          if (byDate != 0) return byDate;
          final byRecord = a.recordId.compareTo(b.recordId);
          if (byRecord != 0) return byRecord;
          return a.number.compareTo(b.number);
        });

  var remaining = paymentAmount < 0 ? 0.0 : paymentAmount;
  final settled = <SettledStatementEmi>[];
  for (final emi in inCycle) {
    if (remaining <= 0.005) break;
    final take = remaining >= emi.balance ? emi.balance : remaining;
    if (take <= 0.005) continue;
    settled.add(
      SettledStatementEmi(
        recordId: emi.recordId,
        number: emi.number,
        amount: take,
        passThrough: emi.passThrough,
      ),
    );
    remaining -= take;
  }

  final passThrough = settled
      .where((slice) => slice.passThrough)
      .fold(0.0, (sum, slice) => sum + slice.amount);
  final payment = paymentAmount < 0 ? 0.0 : paymentAmount;
  final excluded = passThrough < 0
      ? 0.0
      : (passThrough > payment ? payment : passThrough);

  return StatementEmiSettlement(
    cycle: cycle,
    settled: settled,
    salaryAmount: payment - excluded,
  );
}

/// Borrowed EMIs charged on [cardId]. A lent record linked to one of them
/// marks that whole schedule as pass-through.
///
/// A lent EMI that stores the same [cardId] is not a slice. Pay bill must
/// not reduce outstanding a second time for money the other person covers.
List<CardEmiSlice> cardStatementEmiSlices({
  required String cardId,
  required List<LendRecord> records,
}) {
  final passThroughIds = <String>{};
  for (final record in records) {
    final linked = record.linkedBorrowedRecordId;
    if (record.isLent && linked != null && linked.isNotEmpty) {
      passThroughIds.add(linked);
    }
  }

  final slices = <CardEmiSlice>[];
  for (final record in records) {
    if (record.isLent || record.creditCardId != cardId) continue;
    if (!record.hasEmiSchedule) continue;
    final passThrough = passThroughIds.contains(record.uuid);
    for (final emi in record.installments) {
      slices.add(
        CardEmiSlice(
          recordId: record.uuid,
          number: emi.number,
          dueDate: emi.dueDate,
          balance: emi.balance,
          passThrough: passThrough || emi.isPassThrough,
        ),
      );
    }
  }
  return slices;
}

/// Marks settled installments paid on the schedule.
///
/// Does not create a salary transaction or a card payment. Outstanding moves
/// only with the statement payment that produced [settlement].
List<LendRecord> markCardEmisSettledByStatement({
  required List<LendRecord> records,
  required StatementEmiSettlement settlement,
  required DateTime paidOn,
}) {
  final byRecord = <String, List<SettledStatementEmi>>{};
  for (final slice in settlement.settled) {
    byRecord.putIfAbsent(slice.recordId, () => []).add(slice);
  }

  final updated = <LendRecord>[];
  for (final entry in byRecord.entries) {
    LendRecord? record;
    for (final candidate in records) {
      if (candidate.uuid == entry.key) {
        record = candidate;
        break;
      }
    }
    if (record == null || !record.hasEmiSchedule) continue;

    final installments = record.installments.map((emi) {
      SettledStatementEmi? slice;
      for (final candidate in entry.value) {
        if (candidate.number == emi.number) {
          slice = candidate;
          break;
        }
      }
      if (slice == null) return emi;
      final paid = emi.paidAmount + slice.amount;
      final capped = paid > emi.needToPay ? emi.needToPay : paid;
      return emi.copyWith(
        paidAmount: capped,
        paidDate: paidOn,
        isPassThrough: slice.passThrough || emi.isPassThrough,
        settledWithStatement: true,
      );
    }).toList();

    updated.add(
      LendRecord.withSyncedEmiTotals(
        record.copyWith(installments: installments),
      ),
    );
  }
  return updated;
}
