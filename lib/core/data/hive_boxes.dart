import 'package:hive_flutter/hive_flutter.dart';

class HiveBoxes {
  HiveBoxes._();

  static const transactions = 'transactions';
  static const lendRecords = 'lend_records';
  static const sinkingFunds = 'sinking_funds';
  static const investments = 'investments';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox<Map>(transactions),
      Hive.openBox<Map>(lendRecords),
      Hive.openBox<Map>(sinkingFunds),
      Hive.openBox<Map>(investments),
    ]);
  }

  static Box<Map> get transactionsBox => Hive.box<Map>(transactions);
  static Box<Map> get lendRecordsBox => Hive.box<Map>(lendRecords);
  static Box<Map> get sinkingFundsBox => Hive.box<Map>(sinkingFunds);
  static Box<Map> get investmentsBox => Hive.box<Map>(investments);
}
