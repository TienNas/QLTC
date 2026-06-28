import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';

final selectedCategoryTypeProvider = StateProvider<String>((ref) {
  return 'expense';
});

final categoryListProvider = FutureProvider.autoDispose<List<Category>>((
  ref,
) async {
  final repository = ref.watch(categoryRepositoryProvider);
  final type = ref.watch(selectedCategoryTypeProvider);

  return repository.getActiveCategories(type: type);
});
