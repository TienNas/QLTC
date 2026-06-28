import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../providers/repository_providers.dart';
import '../../repositories/report_repository.dart';

final selectedReportMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

final monthlyReportProvider = FutureProvider.autoDispose<MonthlyReportData>((
  ref,
) async {
  final repository = ref.watch(reportRepositoryProvider);
  final selectedMonth = ref.watch(selectedReportMonthProvider);

  return repository.getMonthlyReport(month: selectedMonth);
});
