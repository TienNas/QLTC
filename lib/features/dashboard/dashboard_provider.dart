import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../repositories/transaction_repository.dart';
import '../../providers/repository_providers.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.totalWalletBalance,
    required this.recentTransactions,
  });

  final double totalIncome;
  final double totalExpense;
  final double totalWalletBalance;
  final List<RecentTransactionItem> recentTransactions;

  double get remainingThisMonth => totalIncome - totalExpense;
}

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((
  ref,
) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final currentMonth = DateTime.now();

  final totalIncome = await repository.getMonthlyTotalByType(
    type: 'income',
    month: currentMonth,
  );

  final totalExpense = await repository.getMonthlyTotalByType(
    type: 'expense',
    month: currentMonth,
  );

  final totalWalletBalance = await repository.getTotalWalletBalance();

  final recentTransactions = await repository.getRecentTransactions(limit: 5);

  return DashboardSummary(
    totalIncome: totalIncome,
    totalExpense: totalExpense,
    totalWalletBalance: totalWalletBalance,
    recentTransactions: recentTransactions,
  );
});
