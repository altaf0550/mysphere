import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

final selectedMonthProvider = StateProvider<DateTime>(
  (ref) => DateTime(DateTime.now().year, DateTime.now().month),
);

final dashboardProvider = StreamProvider<DashboardSummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final repo = ref.watch(dashboardRepositoryProvider);
  return repo.watchSummary(month);
});

final balanceVisibleProvider = StateProvider<bool>((ref) => true);
