import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';

final walletListProvider = FutureProvider.autoDispose<List<Wallet>>((
  ref,
) async {
  final repository = ref.watch(walletRepositoryProvider);
  return repository.getActiveWallets();
});
