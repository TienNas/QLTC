import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/budget_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/report_repository.dart';
import '../repositories/seed_repository.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/wallet_repository.dart';
import 'database_provider.dart';
import '../repositories/export_repository.dart';
import '../repositories/bill_repository.dart';

final seedRepositoryProvider = Provider<SeedRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return SeedRepository(database);
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return TransactionRepository(database);
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return BudgetRepository(database);
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return ReportRepository(database);
});

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return WalletRepository(database);
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return CategoryRepository(database);
});

final exportRepositoryProvider = Provider<ExportRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return ExportRepository(database);
});

final billRepositoryProvider = Provider<BillRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return BillRepository(database);
});
