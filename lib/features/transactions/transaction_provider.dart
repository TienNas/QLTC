import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../providers/repository_providers.dart';
import '../../repositories/transaction_repository.dart';

enum TransactionTypeFilter { all, income, expense }

enum TransactionDateFilter { all, today, thisMonth }

final transactionTypeFilterProvider = StateProvider<TransactionTypeFilter>((
  ref,
) {
  return TransactionTypeFilter.all;
});

final transactionDateFilterProvider = StateProvider<TransactionDateFilter>((
  ref,
) {
  return TransactionDateFilter.thisMonth;
});

final transactionSearchQueryProvider = StateProvider<String>((ref) {
  return '';
});

final transactionListProvider =
    FutureProvider.autoDispose<List<TransactionListItem>>((ref) async {
      final repository = ref.watch(transactionRepositoryProvider);
      final typeFilter = ref.watch(transactionTypeFilterProvider);
      final dateFilter = ref.watch(transactionDateFilterProvider);
      final searchQuery = ref.watch(transactionSearchQueryProvider);

      String? type;

      if (typeFilter == TransactionTypeFilter.income) {
        type = 'income';
      } else if (typeFilter == TransactionTypeFilter.expense) {
        type = 'expense';
      }

      DateTime? startDate;
      DateTime? endDate;

      final now = DateTime.now();

      if (dateFilter == TransactionDateFilter.today) {
        startDate = DateTime(now.year, now.month, now.day);
        endDate = startDate.add(const Duration(days: 1));
      } else if (dateFilter == TransactionDateFilter.thisMonth) {
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
      }

      return repository.getTransactions(
        type: type,
        startDate: startDate,
        endDate: endDate,
        keyword: searchQuery,
      );
    });
