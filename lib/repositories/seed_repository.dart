import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class SeedRepository {
  SeedRepository(this._database);

  final AppDatabase _database;

  Future<void> seedDefaultDataIfNeeded() async {
    await _seedDefaultWalletIfNeeded();
    await _seedDefaultCategoriesIfNeeded();
  }

  Future<void> _seedDefaultWalletIfNeeded() async {
    final wallets = await _database.select(_database.wallets).get();

    if (wallets.isNotEmpty) return;

    await _database
        .into(_database.wallets)
        .insert(
          WalletsCompanion.insert(
            name: 'Tiền mặt',
            type: const Value('cash'),
            initialBalance: const Value(0),
            currentBalance: const Value(0),
            isArchived: const Value(false),
          ),
        );
  }

  Future<void> _seedDefaultCategoriesIfNeeded() async {
    final categories = await _database.select(_database.categories).get();

    if (categories.isNotEmpty) return;

    final defaultExpenseCategories = [
      'Ăn uống',
      'Đi lại',
      'Mua sắm',
      'Hóa đơn',
      'Sức khỏe',
      'Giáo dục',
      'Giải trí',
      'Gia đình',
      'Khác',
    ];

    final defaultIncomeCategories = [
      'Lương',
      'Thưởng',
      'Freelance',
      'Kinh doanh',
      'Gia đình gửi',
      'Lãi tiết kiệm',
      'Khác',
    ];

    for (final name in defaultExpenseCategories) {
      await _database
          .into(_database.categories)
          .insert(
            CategoriesCompanion.insert(
              name: name,
              type: 'expense',
              isDefault: const Value(true),
              isArchived: const Value(false),
            ),
          );
    }

    for (final name in defaultIncomeCategories) {
      await _database
          .into(_database.categories)
          .insert(
            CategoriesCompanion.insert(
              name: name,
              type: 'income',
              isDefault: const Value(true),
              isArchived: const Value(false),
            ),
          );
    }
  }
}
