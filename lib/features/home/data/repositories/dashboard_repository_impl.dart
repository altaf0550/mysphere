import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/data/firestore_month_query.dart';
import 'package:mysphere/core/data/hive_boxes.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/goals/data/models/sinking_fund_model.dart';
import 'package:mysphere/features/goals/domain/entities/sinking_fund_contribution.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:mysphere/features/investments/data/models/investment_model.dart';
import 'package:mysphere/features/lend/data/models/lend_record_model.dart';
import 'package:mysphere/features/transactions/data/models/transaction_model.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

abstract class DashboardRepository {
  Future<Result<DashboardSummary>> getSummary(DateTime month);
  Stream<DashboardSummary> watchSummary(DateTime month);
}

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) : _auth = auth,
       _firestore = firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  bool _didAttemptMigration = false;

  DocumentReference<Map<String, dynamic>>? get _userDocOrNull {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid);
  }

  @override
  Future<Result<DashboardSummary>> getSummary(DateTime month) async {
    try {
      return Right(await _buildSummary(month));
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Stream<DashboardSummary> watchSummary(DateTime month) async* {
    final userDoc = _userDocOrNull;
    if (userDoc == null) {
      yield DashboardSummary.empty;
      return;
    }

    await _migrateLocalIfNeeded();

    final controller = StreamController<DashboardSummary>();
    QuerySnapshot<Map<String, dynamic>>? txnSnap;
    QuerySnapshot<Map<String, dynamic>>? actSnap;
    QuerySnapshot<Map<String, dynamic>>? lendSnap;
    QuerySnapshot<Map<String, dynamic>>? fundSnap;
    QuerySnapshot<Map<String, dynamic>>? invSnap;

    void emit() {
      final txns = txnSnap;
      final acts = actSnap;
      final lends = lendSnap;
      final funds = fundSnap;
      final invs = invSnap;
      if (txns == null ||
          acts == null ||
          lends == null ||
          funds == null ||
          invs == null) {
        return;
      }
      if (controller.isClosed) return;
      try {
        controller.add(
          _composeSummary(
            month,
            txns.docs.map((d) => d.data()),
            acts.docs.map((d) => d.data()),
            lends.docs.map((d) => d.data()),
            funds.docs.map((d) => d.data()),
            invs.docs.map((d) => d.data()),
          ),
        );
      } catch (e, st) {
        controller.addError(_mapError(e), st);
      }
    }

    final subscriptions = [
      firestoreMonthDateQuery(
        userDoc.collection('transactions'),
        month,
      ).snapshots().listen((snap) {
        txnSnap = snap;
        emit();
      }, onError: controller.addError),
      firestoreMonthDateQuery(
        userDoc.collection('credit_card_activities'),
        month,
      ).snapshots().listen((snap) {
        actSnap = snap;
        emit();
      }, onError: controller.addError),
      userDoc.collection('lend_records').snapshots().listen((snap) {
        lendSnap = snap;
        emit();
      }, onError: controller.addError),
      userDoc.collection('sinking_funds').snapshots().listen((snap) {
        fundSnap = snap;
        emit();
      }, onError: controller.addError),
      userDoc.collection('investments').snapshots().listen((snap) {
        invSnap = snap;
        emit();
      }, onError: controller.addError),
    ];

    try {
      yield* controller.stream;
    } finally {
      for (final sub in subscriptions) {
        await sub.cancel();
      }
      await controller.close();
    }
  }

  Future<DashboardSummary> _buildSummary(DateTime month) async {
    final userDoc = _userDocOrNull;
    if (userDoc == null) return DashboardSummary.empty;

    await _migrateLocalIfNeeded();

    final txnSnap = await firestoreMonthDateQuery(
      userDoc.collection('transactions'),
      month,
    ).get();
    final actSnap = await firestoreMonthDateQuery(
      userDoc.collection('credit_card_activities'),
      month,
    ).get();
    final lendSnap = await userDoc.collection('lend_records').get();
    final fundSnap = await userDoc.collection('sinking_funds').get();
    final invSnap = await userDoc.collection('investments').get();

    return _composeSummary(
      month,
      txnSnap.docs.map((d) => d.data()),
      actSnap.docs.map((d) => d.data()),
      lendSnap.docs.map((d) => d.data()),
      fundSnap.docs.map((d) => d.data()),
      invSnap.docs.map((d) => d.data()),
    );
  }

  DashboardSummary _composeSummary(
    DateTime month,
    Iterable<Map<String, dynamic>> txnDocs,
    Iterable<Map<String, dynamic>> actDocs,
    Iterable<Map<String, dynamic>> lendDocs,
    Iterable<Map<String, dynamic>> fundDocs,
    Iterable<Map<String, dynamic>> invDocs,
  ) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);

    final monthTxns = <Transaction>[];
    for (final data in txnDocs) {
      try {
        monthTxns.add(_txnFromMap(data));
      } catch (_) {}
    }
    monthTxns.sort((a, b) => b.date.compareTo(a.date));

    double income = 0;
    double salaryIncome = 0;
    double lentReceivedFromTxns = 0;
    double expense = 0;
    final breakdown = <String, double>{};
    final lendLinkedExpense = <String, double>{};
    final lendLinkedIncome = <String, double>{};
    final salaryExpenseTxnIds = <String>{};

    for (final t in monthTxns) {
      if (t.type == TransactionType.income) {
        income += t.amount;
        if (t.categoryId == 'salary') {
          salaryIncome += t.amount;
        }
        final lendId = t.lendRecordId;
        if (lendId != null && lendId.isNotEmpty) {
          lentReceivedFromTxns += t.amount;
          lendLinkedIncome[lendId] = (lendLinkedIncome[lendId] ?? 0) + t.amount;
        }
        continue;
      }
      if (!t.hitsSalaryBudget) continue;

      final lendId = t.lendRecordId;
      if (lendId != null && lendId.isNotEmpty) {
        lendLinkedExpense[lendId] = (lendLinkedExpense[lendId] ?? 0) + t.amount;
        continue;
      }

      // Portfolio SIP / investment cash-outs are tallied in investmentOutflow.
      final investmentId = t.investmentId;
      if (investmentId != null && investmentId.isNotEmpty) {
        continue;
      }

      expense += t.amount;
      salaryExpenseTxnIds.add(t.uuid);
      breakdown[t.categoryId] = (breakdown[t.categoryId] ?? 0) + t.amount;
    }

    // Card bill pays leave the bank account.
    double cardBills = 0;
    double cardBillsAlreadyInExpense = 0;
    for (final data in actDocs) {
      try {
        final a = CreditCardActivity.fromMap(data);
        if (a.type != CreditCardActivityType.payment) continue;
        if (!_inMonth(a.date, start, end)) continue;
        final linked = a.linkedTransactionUuid;
        final userSpend = a.userSpendAmount ?? a.amount;
        if (linked != null && salaryExpenseTxnIds.contains(linked)) {
          cardBillsAlreadyInExpense += userSpend;
        } else {
          cardBills += userSpend;
        }
      } catch (_) {}
    }
    if (cardBillsAlreadyInExpense > 0) {
      expense = (expense - cardBillsAlreadyInExpense).clamp(
        0.0,
        double.infinity,
      );
      cardBills += cardBillsAlreadyInExpense;
      final billsCat = breakdown['bills'];
      if (billsCat != null) {
        final next = (billsCat - cardBillsAlreadyInExpense).clamp(
          0.0,
          double.infinity,
        );
        if (next == 0) {
          breakdown.remove('bills');
        } else {
          breakdown['bills'] = next;
        }
      }
    }

    double lentOwed = 0;
    double borrowedOwed = 0;
    double debtPaid = 0;
    double debtDue = 0;
    double lentOut = 0;
    double lentReceivedFromSchedules = 0;
    for (final data in lendDocs) {
      try {
        final l = _lendFromMap(data);
        final remaining = l.remaining.clamp(0.0, double.infinity);
        if (l.status != LendStatus.settled) {
          if (l.isLent) {
            lentOwed += remaining;
          } else {
            borrowedOwed += remaining;
          }
        }

        final linkedExpense = lendLinkedExpense[l.uuid] ?? 0;
        final linkedIncome = lendLinkedIncome[l.uuid] ?? 0;
        if (l.isLent) {
          final isCashOut =
              l.kind == LendRecordKind.cash ||
              l.kind == LendRecordKind.cardPurchase;
          if (isCashOut && _inMonth(l.date, start, end)) {
            lentOut += l.totalAmount;
          }
          // Recoveries this month (EMI / finance / cash) from people who owe you.
          final recovered = _lentReceivedInMonth(l, start, end);
          if (recovered > linkedIncome) {
            lentReceivedFromSchedules += recovered - linkedIncome;
          }
        } else {
          // Cash you borrowed is In, not "Received" from people who owe you.
          if (linkedIncome > 0) {
            lentReceivedFromTxns = (lentReceivedFromTxns - linkedIncome).clamp(
              0.0,
              double.infinity,
            );
          }
          final paidAndDue = _borrowedMonthImpact(l, start, end);
          debtPaid += paidAndDue.$1 > linkedExpense
              ? paidAndDue.$1
              : linkedExpense;
          debtDue += paidAndDue.$2;
        }
      } catch (_) {}
    }

    final lentReceived = lentReceivedFromTxns + lentReceivedFromSchedules;
    income += lentReceivedFromSchedules;

    final funds = <SinkingFund>[];
    for (final data in fundDocs) {
      try {
        funds.add(_fundFromMap(data));
      } catch (_) {}
    }

    final investments = <Investment>[];
    for (final data in invDocs) {
      try {
        investments.add(_invFromMap(data));
      } catch (_) {}
    }

    final investmentOutflow = _investmentOutflowForMonth(
      investments,
      monthTxns,
      start,
      end,
    );
    final sinkingOutflow = funds.fold<double>(
      0,
      (sum, fund) => sum + fund.contributedInMonth(start),
    );

    return DashboardSummary(
      totalIncome: income,
      salaryIncome: salaryIncome,
      lentReceivedThisMonth: lentReceived,
      totalExpense: expense,
      cardBillsPaidThisMonth: cardBills,
      investmentOutflow: investmentOutflow,
      debtPaidThisMonth: debtPaid,
      debtDueThisMonth: debtDue,
      sinkingOutflow: sinkingOutflow,
      lentOutThisMonth: lentOut,
      recentTransactions: monthTxns.take(5).toList(),
      categoryBreakdown: breakdown,
      totalLentOwed: lentOwed,
      totalBorrowedOwed: borrowedOwed,
      sinkingFunds: funds,
      investments: investments,
    );
  }

  /// Money received this month on lent records (people paying you back).
  double _lentReceivedInMonth(LendRecord record, DateTime start, DateTime end) {
    if (!record.isLent) return 0;
    double received = 0;
    if (record.hasEmiSchedule) {
      for (final emi in record.installments) {
        if (emi.paidDate != null &&
            _inMonth(emi.paidDate!, start, end) &&
            emi.cashflowAmount > 0) {
          received += emi.cashflowAmount;
        }
      }
      return received;
    }
    if (record.usesReducingBalance) {
      for (final payment in record.financePayments) {
        if (_inMonth(payment.date, start, end) && payment.amount > 0) {
          received += payment.amount;
        }
      }
      return received;
    }
    if (record.hasFinanceSchedule) {
      for (final entry in record.financeInstallments) {
        if (entry.paidDate != null &&
            _inMonth(entry.paidDate!, start, end) &&
            entry.paidAmount > 0) {
          received += entry.paidAmount;
        }
      }
      return received;
    }
    // Cash lend without dated payments — no schedule signal.
    return 0;
  }

  /// Returns (paidThisMonth, stillDueThisMonth) for borrowed records.
  (double, double) _borrowedMonthImpact(
    LendRecord record,
    DateTime start,
    DateTime end,
  ) {
    double paid = 0;
    double due = 0;

    if (record.hasEmiSchedule) {
      for (final emi in record.installments) {
        if (emi.paidDate != null && _inMonth(emi.paidDate!, start, end)) {
          paid += emi.cashflowAmount;
        } else if (_inMonth(emi.dueDate, start, end) && !emi.isPaid) {
          due += emi.balance;
        }
      }
      return (paid, due);
    }

    if (record.usesReducingBalance) {
      for (final payment in record.financePayments) {
        if (_inMonth(payment.date, start, end)) {
          paid += payment.amount;
        }
      }
      final ledger = record.financeLedger;
      final next = ledger?.nextInterestDueDate;
      if (record.status != LendStatus.settled &&
          next != null &&
          _inMonth(next, start, end)) {
        final interestDue = (ledger!.unpaidInterest + ledger.accruedInterest)
            .clamp(0.0, double.infinity);
        if (interestDue > 0) {
          due += interestDue;
        } else if (ledger.outstandingPrincipal > 0 &&
            record.interestRatePerHundred != null) {
          due +=
              ledger.outstandingPrincipal *
              (record.interestRatePerHundred! / 100);
        }
      }
      return (paid, due);
    }

    if (record.hasFinanceSchedule) {
      for (final entry in record.financeInstallments) {
        if (entry.paidDate != null && _inMonth(entry.paidDate!, start, end)) {
          paid += entry.paidAmount;
        } else if (_inMonth(entry.dueDate, start, end) &&
            entry.paidAmount < entry.needToPay) {
          due += (entry.needToPay - entry.paidAmount).clamp(
            0.0,
            double.infinity,
          );
        }
      }
      return (paid, due);
    }

    // Cash / card without schedule: attribute unpaid remaining as due if
    // the borrow started this month or is still open; payments aren't dated.
    if (record.status != LendStatus.settled) {
      if (_inMonth(record.date, start, end)) {
        due += (record.totalAmount - record.paidAmount).clamp(
          0.0,
          double.infinity,
        );
      }
    }
    return (paid, due);
  }

  double _investmentOutflowForMonth(
    List<Investment> investments,
    List<Transaction> monthTxns,
    DateTime start,
    DateTime end,
  ) {
    double total = 0;
    final sipCovered = <String>{};
    final activeInvestmentIds = investments.map((i) => i.uuid).toSet();

    for (final inv in investments) {
      if (inv.plan == InvestmentPlan.sip) {
        final paid = inv.sipPaidBetween(start, end);
        if (paid > 0.009) {
          total += paid;
          sipCovered.add(inv.uuid);
        }
      } else {
        final investedOn = inv.investedDate ?? inv.lastUpdated;
        if (_inMonth(investedOn, start, end)) {
          total += inv.investedAmount;
        }
      }
    }

    for (final t in monthTxns) {
      if (t.type != TransactionType.expense) continue;
      final id = t.investmentId;
      if (id == null || id.isEmpty) continue;
      if (!activeInvestmentIds.contains(id)) continue;
      if (sipCovered.contains(id)) continue;
      total += t.amount;
    }

    return total;
  }

  bool _inMonth(DateTime date, DateTime start, DateTime end) =>
      !date.isBefore(start) && date.isBefore(end);

  Transaction _txnFromMap(Map<String, dynamic> m) => Transaction(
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

  LendRecord _lendFromMap(Map<String, dynamic> m) {
    return LendRecord(
      uuid: m['uuid'] as String,
      personName: m['personName'] as String,
      totalAmount: (m['totalAmount'] as num).toDouble(),
      paidAmount: (m['paidAmount'] as num).toDouble(),
      direction: parseLendDirection(m['direction'] as String),
      status: parseLendStatus(m['status'] as String),
      kind: parseLendRecordKind(m['kind'] as String?),
      itemName: m['itemName'] as String?,
      monthlyEmiAmount: (m['monthlyEmiAmount'] as num?)?.toDouble(),
      totalInstallments: m['totalInstallments'] as int?,
      paidInstallments: m['paidInstallments'] as int? ?? 0,
      installments: parseInstallments(m['installments']),
      principalAmount: (m['principalAmount'] as num?)?.toDouble(),
      interestRatePerHundred: (m['interestRatePerHundred'] as num?)?.toDouble(),
      financeTenureMonths: m['financeTenureMonths'] as int?,
      financeRepaymentStyle: parseFinanceRepaymentStyle(
        m['financeRepaymentStyle'] as String?,
      ),
      financeInstallments: parseFinanceInstallments(m['financeInstallments']),
      financePayments: parseFinancePayments(m['financePayments']),
      date: DateTime.parse(m['date'] as String),
      note: m['note'] as String?,
      dueDate: m['dueDate'] != null
          ? DateTime.parse(m['dueDate'] as String)
          : null,
      contactPhone: m['contactPhone'] as String?,
      creditCardId: m['creditCardId'] as String?,
      linkedBorrowedRecordId: m['linkedBorrowedRecordId'] as String?,
      purposeGroup: m['purposeGroup'] as String?,
    );
  }

  SinkingFund _fundFromMap(Map<String, dynamic> m) {
    var contributions = parseContributions(m['contributions']);
    final savedAmount = (m['savedAmount'] as num).toDouble();
    if (contributions.isEmpty && savedAmount > 0) {
      final createdAt = m['createdAt'] != null
          ? DateTime.tryParse(m['createdAt'] as String)
          : null;
      contributions = [
        SinkingFundContribution(
          uuid: '${m['uuid']}-legacy',
          amount: savedAmount,
          date: createdAt ?? DateTime.now(),
        ),
      ];
    }
    return SinkingFund.withSyncedTotals(
      SinkingFund(
        uuid: m['uuid'] as String,
        name: m['name'] as String,
        targetAmount: (m['targetAmount'] as num).toDouble(),
        savedAmount: savedAmount,
        targetDate: DateTime.parse(m['targetDate'] as String),
        description: m['description'] as String?,
        iconName: m['iconName'] as String?,
        contributions: contributions,
      ),
    );
  }

  Investment _invFromMap(Map<String, dynamic> m) => Investment(
    uuid: m['uuid'] as String,
    name: m['name'] as String,
    type: parseInvestmentType(m['type'] as String),
    plan: parseInvestmentPlan(m['plan'] as String?),
    investedAmount: (m['investedAmount'] as num).toDouble(),
    currentValue: (m['currentValue'] as num).toDouble(),
    lastUpdated: DateTime.parse(m['lastUpdated'] as String),
    investedDate: m['investedDate'] != null
        ? DateTime.parse(m['investedDate'] as String)
        : null,
    sipStartDate: m['sipStartDate'] != null
        ? DateTime.parse(m['sipStartDate'] as String)
        : null,
    sipPayDay: parseSipPayDay(m),
    currentSipAmount: (m['currentSipAmount'] as num?)?.toDouble(),
    sipStatus: parseSipStatus(m['sipStatus'] as String?),
    sipPayments: parseSipPayments(m['sipPayments']),
    savingsPlace: parseSavingsPlace(m['savingsPlace'] as String?),
  );

  Future<void> _migrateLocalIfNeeded() async {
    if (_didAttemptMigration || _auth.currentUser == null) return;
    _didAttemptMigration = true;

    final userDoc = _userDocOrNull;
    if (userDoc == null) return;

    await _migrateBox(
      collection: userDoc.collection('transactions'),
      local: HiveBoxes.transactionsBox.toMap(),
    );
    await _migrateBox(
      collection: userDoc.collection('lend_records'),
      local: HiveBoxes.lendRecordsBox.toMap(),
    );
    await _migrateBox(
      collection: userDoc.collection('sinking_funds'),
      local: HiveBoxes.sinkingFundsBox.toMap(),
    );
    await _migrateBox(
      collection: userDoc.collection('investments'),
      local: HiveBoxes.investmentsBox.toMap(),
    );
  }

  Future<void> _migrateBox({
    required CollectionReference<Map<String, dynamic>> collection,
    required Map<dynamic, dynamic> local,
  }) async {
    final remote = await collection.limit(1).get();
    if (remote.docs.isNotEmpty || local.isEmpty) return;

    final batch = _firestore.batch();
    for (final entry in local.entries) {
      batch.set(
        collection.doc(entry.key as String),
        Map<String, dynamic>.from(entry.value as Map),
      );
    }
    await batch.commit();
  }

  CacheFailure _mapError(Object error) {
    if (error is Failure) {
      return CacheFailure(error.message);
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return const CacheFailure(
          'Cloud permission denied. Deploy Firestore rules, then retry.',
        );
      }
      return CacheFailure(error.message ?? error.code);
    }
    return CacheFailure(error.toString());
  }
}
