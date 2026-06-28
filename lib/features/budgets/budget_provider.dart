import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/budget_repository.dart';

final selectedBudgetMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

final expenseCategoriesForBudgetProvider =
    FutureProvider.autoDispose<List<Category>>((ref) async {
      final repository = ref.watch(budgetRepositoryProvider);
      return repository.getExpenseCategories();
    });

final budgetOverviewProvider =
    FutureProvider.autoDispose<List<BudgetOverviewItem>>((ref) async {
      final repository = ref.watch(budgetRepositoryProvider);
      final selectedMonth = ref.watch(selectedBudgetMonthProvider);

      return repository.getBudgetOverview(month: selectedMonth);
    });
