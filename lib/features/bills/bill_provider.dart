import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../providers/repository_providers.dart';
import '../../repositories/bill_repository.dart';

final selectedBillMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

final billListProvider = FutureProvider.autoDispose<List<BillListItem>>((ref) {
  final repository = ref.watch(billRepositoryProvider);
  final selectedMonth = ref.watch(selectedBillMonthProvider);

  return repository.getBillsByMonth(month: selectedMonth);
});
