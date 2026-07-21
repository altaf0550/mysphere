import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mysphere/core/data/hive_boxes.dart';

final hiveReadyProvider = Provider<bool>((ref) {
  return Hive.isBoxOpen(HiveBoxes.transactions);
});
