import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/seed_repository.dart';
import '../repositories/transaction_repository.dart';
import 'database_provider.dart';

final seedRepositoryProvider = Provider<SeedRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return SeedRepository(database);
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return TransactionRepository(database);
});
