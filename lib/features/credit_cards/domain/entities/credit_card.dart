import 'package:mysphere/core/constants/app_constants.dart';

class CreditLimitGroup {
  const CreditLimitGroup({
    required this.uuid,
    required this.name,
    required this.sharedLimit,
    required this.updatedAt,
  });

  final String uuid;
  final String name;
  final double sharedLimit;
  final DateTime updatedAt;

  CreditLimitGroup copyWith({
    String? name,
    double? sharedLimit,
    DateTime? updatedAt,
  }) {
    return CreditLimitGroup(
      uuid: uuid,
      name: name ?? this.name,
      sharedLimit: sharedLimit ?? this.sharedLimit,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'uuid': uuid,
    'name': name,
    'sharedLimit': sharedLimit,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CreditLimitGroup.fromMap(Map<String, dynamic> map) {
    return CreditLimitGroup(
      uuid: map['uuid'] as String? ?? '',
      name: map['name'] as String? ?? 'Shared limit',
      sharedLimit: (map['sharedLimit'] as num?)?.toDouble() ?? 0,
      updatedAt: map['updatedAt'] is String
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}

class CreditCard {
  const CreditCard({
    required this.uuid,
    required this.bankName,
    required this.network,
    required this.lastSixDigits,
    required this.creditLimit,
    required this.statementDay,
    required this.dueDay,
    required this.outstandingBalance,
    required this.statementDueAmount,
    required this.updatedAt,
    required this.createdAt,
    this.lastStatementTotal = 0,
    this.isShareable = false,
    this.nickname,
    this.limitGroupId,
    this.note,
    this.colorHex,
  });

  final String uuid;
  final String bankName;
  final CreditCardNetwork network;

  /// Last 6 digits only — privacy-friendly identifier.
  final String lastSixDigits;
  final String? nickname;

  /// Own limit when not in a shared group.
  final double creditLimit;

  /// When set, this card shares [CreditLimitGroup.sharedLimit] with siblings.
  final String? limitGroupId;

  /// Waiting to be linked, or already in a shared pool.
  /// Solo shareable cards keep individual limit until another card maps in.
  final bool isShareable;

  /// Day of month statement generates (1–28).
  final int statementDay;

  /// Day of month payment is due (1–28).
  final int dueDay;

  /// Total amount currently owed on this card (drives available credit).
  final double outstandingBalance;

  /// Remaining amount still unpaid on the latest bill / statement.
  /// New purchases do NOT increase this — only a new statement or manual edit does.
  final double statementDueAmount;

  /// Snapshot of last generated statement total (for display, like bank apps).
  final double lastStatementTotal;

  final String? note;
  final int? colorHex;
  final DateTime updatedAt;
  final DateTime createdAt;

  String get displayName => (nickname != null && nickname!.trim().isNotEmpty)
      ? nickname!.trim()
      : '$bankName •••${lastSixDigits.length >= 4 ? lastSixDigits.substring(lastSixDigits.length - 4) : lastSixDigits}';

  /// Name for the card face, where the number is already on show and the
  /// trailing digits in [displayName] would only repeat it.
  String get faceName {
    final nick = nickname?.trim();
    return (nick != null && nick.isNotEmpty) ? nick : bankName;
  }

  /// The number as it reads on the plastic: four groups of four, with only the
  /// stored digits revealed.
  String get maskedNumber {
    final six = lastSixDigits.padLeft(6, '0');
    return '•••• •••• ••${six.substring(0, 2)} ${six.substring(2)}';
  }

  bool get hasSharedLimit =>
      limitGroupId != null && limitGroupId!.trim().isNotEmpty;

  /// Shareable but not yet mapped to another card.
  bool get isAwaitingSharedPartner => isShareable && !hasSharedLimit;

  DateTime nextDueDate({DateTime? from}) {
    final now = from ?? DateTime.now();
    final day = dueDay.clamp(1, 28);
    final today = DateTime(now.year, now.month, now.day);
    var candidate = DateTime(now.year, now.month, day);
    if (candidate.isBefore(today)) {
      candidate = DateTime(now.year, now.month + 1, day);
    }
    return candidate;
  }

  /// Date that belongs to the current bill: this month's due day while an
  /// amount is still unpaid (even if that day has passed). Otherwise the next
  /// upcoming due date.
  DateTime billDueDate({DateTime? from}) {
    final now = from ?? DateTime.now();
    if (statementDueAmount > 0.005) {
      return DateTime(now.year, now.month, dueDay.clamp(1, 28));
    }
    return nextDueDate(from: now);
  }

  int get daysUntilDue => daysUntilBillDue();

  int daysUntilBillDue({DateTime? from}) {
    final now = from ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return billDueDate(from: now).difference(today).inDays;
  }

  bool get isDueSoon {
    if (statementDueAmount <= 0.005) return false;
    final days = daysUntilBillDue();
    return days >= 0 && days <= 5;
  }

  bool get isOverdue {
    if (statementDueAmount <= 0.005) return false;
    return daysUntilBillDue() < 0;
  }

  bool get isDueToday {
    if (statementDueAmount <= 0.005) return false;
    return daysUntilBillDue() == 0;
  }

  bool get hasBillDue => statementDueAmount > 0.005;

  /// Unpaid bill, paid this cycle, or nothing on the statement.
  CreditCardBillState get billState {
    if (hasBillDue) return CreditCardBillState.due;
    if (lastStatementTotal > 0.005) return CreditCardBillState.paid;
    return CreditCardBillState.none;
  }

  double utilization(double effectiveLimit) {
    if (effectiveLimit <= 0) return 0;
    return (outstandingBalance / effectiveLimit).clamp(0.0, 2.0);
  }

  CreditCard copyWith({
    String? bankName,
    CreditCardNetwork? network,
    String? lastSixDigits,
    String? nickname,
    double? creditLimit,
    String? limitGroupId,
    bool? isShareable,
    int? statementDay,
    int? dueDay,
    double? outstandingBalance,
    double? statementDueAmount,
    double? lastStatementTotal,
    String? note,
    int? colorHex,
    DateTime? updatedAt,
    bool clearNickname = false,
    bool clearLimitGroup = false,
    bool clearNote = false,
  }) {
    return CreditCard(
      uuid: uuid,
      bankName: bankName ?? this.bankName,
      network: network ?? this.network,
      lastSixDigits: lastSixDigits ?? this.lastSixDigits,
      nickname: clearNickname ? null : (nickname ?? this.nickname),
      creditLimit: creditLimit ?? this.creditLimit,
      limitGroupId: clearLimitGroup
          ? null
          : (limitGroupId ?? this.limitGroupId),
      isShareable: isShareable ?? this.isShareable,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      statementDueAmount: statementDueAmount ?? this.statementDueAmount,
      lastStatementTotal: lastStatementTotal ?? this.lastStatementTotal,
      note: clearNote ? null : (note ?? this.note),
      colorHex: colorHex ?? this.colorHex,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'uuid': uuid,
    'bankName': bankName,
    'network': network.name,
    'lastSixDigits': lastSixDigits,
    if (nickname != null) 'nickname': nickname,
    'creditLimit': creditLimit,
    if (limitGroupId != null) 'limitGroupId': limitGroupId,
    'isShareable': isShareable,
    'statementDay': statementDay,
    'dueDay': dueDay,
    'outstandingBalance': outstandingBalance,
    'statementDueAmount': statementDueAmount,
    'lastStatementTotal': lastStatementTotal,
    if (note != null) 'note': note,
    if (colorHex != null) 'colorHex': colorHex,
    'updatedAt': updatedAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory CreditCard.fromMap(Map<String, dynamic> map) {
    final due = (map['statementDueAmount'] as num?)?.toDouble() ?? 0;
    final lastStmt = (map['lastStatementTotal'] as num?)?.toDouble();
    return CreditCard(
      uuid: map['uuid'] as String? ?? '',
      bankName: map['bankName'] as String? ?? 'Bank',
      network: _parseNetwork(map['network'] as String?),
      lastSixDigits: map['lastSixDigits'] as String? ?? '000000',
      nickname: map['nickname'] as String?,
      creditLimit: (map['creditLimit'] as num?)?.toDouble() ?? 0,
      limitGroupId: map['limitGroupId'] as String?,
      isShareable:
          map['isShareable'] as bool? ??
          ((map['limitGroupId'] as String?)?.isNotEmpty ?? false),
      statementDay: (map['statementDay'] as num?)?.toInt() ?? 1,
      dueDay: (map['dueDay'] as num?)?.toInt() ?? 15,
      outstandingBalance: (map['outstandingBalance'] as num?)?.toDouble() ?? 0,
      statementDueAmount: due,
      lastStatementTotal: lastStmt ?? due,
      note: map['note'] as String?,
      colorHex: (map['colorHex'] as num?)?.toInt(),
      updatedAt: map['updatedAt'] is String
          ? DateTime.parse(map['updatedAt'] as String)
          : DateTime.now(),
      createdAt: map['createdAt'] is String
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }

  static CreditCardNetwork _parseNetwork(String? raw) {
    return CreditCardNetwork.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => CreditCardNetwork.other,
    );
  }
}

enum CreditCardBillState {
  /// Statement amount still unpaid. These sit at the top of the wallet.
  due,

  /// Bill was paid this cycle. Sit under unpaid cards.
  paid,

  /// No statement due. Sit at the bottom.
  none,
}

int compareCreditCardsByBill(CreditCard a, CreditCard b, {DateTime? now}) {
  final byState = a.billState.index.compareTo(b.billState.index);
  if (byState != 0) return byState;
  if (a.billState == CreditCardBillState.due) {
    final byDays = a
        .daysUntilBillDue(from: now)
        .compareTo(b.daysUntilBillDue(from: now));
    if (byDays != 0) return byDays;
    return b.statementDueAmount.compareTo(a.statementDueAmount);
  }
  if (a.billState == CreditCardBillState.paid) {
    return a.billDueDate(from: now).compareTo(b.billDueDate(from: now));
  }
  return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
}

class CreditCardActivity {
  const CreditCardActivity({
    required this.uuid,
    required this.cardId,
    required this.type,
    required this.amount,
    required this.title,
    required this.date,
    required this.createdAt,
    this.feeAmount = 0,
    this.note,
    this.linkedTransactionUuid,
    this.linkedLendRecordId,
    this.affectsStatementDue = true,
    this.userSpendAmount,
  });

  final String uuid;
  final String cardId;
  final CreditCardActivityType type;
  final double amount;
  final double feeAmount;
  final String title;
  final DateTime date;
  final String? note;
  final String? linkedTransactionUuid;
  final String? linkedLendRecordId;

  /// Bill payments reduce statement due; a separate EMI pay does not.
  final bool affectsStatementDue;

  /// How much of [amount] is the user's spend. Pass-through inside a
  /// statement is omitted. Null keeps the older rule: the whole payment counts.
  final double? userSpendAmount;
  final DateTime createdAt;

  bool get isLinkedToLend {
    final id = linkedLendRecordId;
    return id != null && id.isNotEmpty;
  }

  double get outstandingDelta {
    return switch (type) {
      CreditCardActivityType.purchase => amount,
      CreditCardActivityType.payment => -amount,
      CreditCardActivityType.cashDraw => amount + feeAmount,
      CreditCardActivityType.charge => amount + feeAmount,
      CreditCardActivityType.adjustment => amount,
    };
  }

  Map<String, dynamic> toMap() => {
    'uuid': uuid,
    'cardId': cardId,
    'type': type.name,
    'amount': amount,
    'feeAmount': feeAmount,
    'title': title,
    'date': date.toIso8601String(),
    if (note != null) 'note': note,
    if (linkedTransactionUuid != null)
      'linkedTransactionUuid': linkedTransactionUuid,
    if (linkedLendRecordId != null) 'linkedLendRecordId': linkedLendRecordId,
    'affectsStatementDue': affectsStatementDue,
    if (userSpendAmount != null) 'userSpendAmount': userSpendAmount,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CreditCardActivity.fromMap(Map<String, dynamic> map) {
    final type = CreditCardActivityType.values.firstWhere(
      (e) => e.name == map['type'],
      orElse: () => CreditCardActivityType.purchase,
    );
    return CreditCardActivity(
      uuid: map['uuid'] as String? ?? '',
      cardId: map['cardId'] as String? ?? '',
      type: type,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      feeAmount: (map['feeAmount'] as num?)?.toDouble() ?? 0,
      title: map['title'] as String? ?? '',
      date: map['date'] is String
          ? DateTime.parse(map['date'] as String)
          : DateTime.now(),
      note: map['note'] as String?,
      linkedTransactionUuid: map['linkedTransactionUuid'] as String?,
      linkedLendRecordId: map['linkedLendRecordId'] as String?,
      affectsStatementDue:
          map['affectsStatementDue'] as bool? ??
          (type == CreditCardActivityType.payment),
      userSpendAmount: (map['userSpendAmount'] as num?)?.toDouble(),
      createdAt: map['createdAt'] is String
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }

  CreditCardActivity copyWith({
    String? title,
    String? note,
    String? linkedLendRecordId,
    bool clearNote = false,
    bool clearLinkedLendRecordId = false,
  }) {
    return CreditCardActivity(
      uuid: uuid,
      cardId: cardId,
      type: type,
      amount: amount,
      feeAmount: feeAmount,
      title: title ?? this.title,
      date: date,
      createdAt: createdAt,
      note: clearNote ? null : (note ?? this.note),
      linkedTransactionUuid: linkedTransactionUuid,
      linkedLendRecordId: clearLinkedLendRecordId
          ? null
          : (linkedLendRecordId ?? this.linkedLendRecordId),
      affectsStatementDue: affectsStatementDue,
      userSpendAmount: userSpendAmount,
    );
  }
}

/// Aggregated view for UI.
class CreditCardView {
  const CreditCardView({
    required this.card,
    required this.effectiveLimit,
    required this.groupOutstanding,
    this.group,
    this.siblingCount = 0,
  });

  final CreditCard card;
  final CreditLimitGroup? group;

  /// Limit used for utilization (shared pool or individual).
  final double effectiveLimit;

  /// Sum of outstanding across shared group (or this card alone).
  final double groupOutstanding;
  final int siblingCount;

  /// This card’s own usage (tracked individually).
  double get cardOutstanding => card.outstandingBalance;

  double get available =>
      (effectiveLimit - groupOutstanding).clamp(0, effectiveLimit);

  double get utilization =>
      effectiveLimit <= 0 ? 0 : (groupOutstanding / effectiveLimit).clamp(0, 2);

  bool get isShared => group != null && siblingCount > 1;

  bool get isShareablePending => card.isAwaitingSharedPartner;
}

List<CreditCardView> buildCreditCardViews({
  required List<CreditCard> cards,
  required List<CreditLimitGroup> groups,
}) {
  final groupMap = {for (final g in groups) g.uuid: g};
  final outstandingByGroup = <String, double>{};
  final countByGroup = <String, int>{};

  for (final card in cards) {
    final gid = card.limitGroupId;
    if (gid == null || gid.isEmpty) continue;
    outstandingByGroup[gid] =
        (outstandingByGroup[gid] ?? 0) + card.outstandingBalance;
    countByGroup[gid] = (countByGroup[gid] ?? 0) + 1;
  }

  final views = cards.map((card) {
    final gid = card.limitGroupId;
    final group = gid != null ? groupMap[gid] : null;
    if (group != null) {
      return CreditCardView(
        card: card,
        group: group,
        effectiveLimit: group.sharedLimit,
        groupOutstanding: outstandingByGroup[gid] ?? card.outstandingBalance,
        siblingCount: countByGroup[gid] ?? 1,
      );
    }
    return CreditCardView(
      card: card,
      effectiveLimit: card.creditLimit,
      groupOutstanding: card.outstandingBalance,
    );
  }).toList();
  views.sort((a, b) => compareCreditCardsByBill(a.card, b.card));
  return views;
}

class CreditCardsOverview {
  const CreditCardsOverview({
    required this.cards,
    required this.groups,
    required this.views,
  });

  final List<CreditCard> cards;
  final List<CreditLimitGroup> groups;
  final List<CreditCardView> views;

  double get totalOutstanding =>
      cards.fold(0.0, (s, c) => s + c.outstandingBalance);

  double get totalDue => cards.fold(0.0, (s, c) => s + c.statementDueAmount);

  /// Unique limit pools available credit (shared pools counted once).
  double get totalAvailableCredit {
    final seenGroups = <String>{};
    var sum = 0.0;
    for (final v in views) {
      final gid = v.card.limitGroupId;
      if (gid != null) {
        if (seenGroups.contains(gid)) continue;
        seenGroups.add(gid);
      }
      sum += v.available;
    }
    return sum;
  }

  double get totalLimit {
    final seenGroups = <String>{};
    var sum = 0.0;
    for (final v in views) {
      final gid = v.card.limitGroupId;
      if (gid != null) {
        if (seenGroups.contains(gid)) continue;
        seenGroups.add(gid);
        sum += v.effectiveLimit;
      } else {
        sum += v.effectiveLimit;
      }
    }
    return sum;
  }
}
