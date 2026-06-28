import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class CategoryRepository {
  CategoryRepository(this._database);

  final AppDatabase _database;

  Future<List<Category>> getActiveCategories({required String type}) {
    return (_database.select(_database.categories)
          ..where((tbl) => tbl.type.equals(type) & tbl.isArchived.equals(false))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
        .get();
  }

  Future<Category> getCategoryById(int categoryId) {
    return (_database.select(
      _database.categories,
    )..where((tbl) => tbl.id.equals(categoryId))).getSingle();
  }

  Future<void> createCategory({
    required String name,
    required String type,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Tên danh mục không được để trống');
    }

    if (type != 'income' && type != 'expense') {
      throw Exception('Loại danh mục không hợp lệ');
    }

    final duplicated =
        await (_database.select(_database.categories)..where(
              (tbl) =>
                  tbl.name.equals(trimmedName) &
                  tbl.type.equals(type) &
                  tbl.isArchived.equals(false),
            ))
            .getSingleOrNull();

    if (duplicated != null) {
      throw Exception('Danh mục này đã tồn tại');
    }

    await _database
        .into(_database.categories)
        .insert(
          CategoriesCompanion.insert(
            name: trimmedName,
            type: type,
            isDefault: const Value(false),
            isArchived: const Value(false),
          ),
        );
  }

  Future<void> updateCategory({
    required int categoryId,
    required String name,
    required String type,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Tên danh mục không được để trống');
    }

    if (type != 'income' && type != 'expense') {
      throw Exception('Loại danh mục không hợp lệ');
    }

    final duplicated =
        await (_database.select(_database.categories)..where(
              (tbl) =>
                  tbl.name.equals(trimmedName) &
                  tbl.type.equals(type) &
                  tbl.id.equals(categoryId).not() &
                  tbl.isArchived.equals(false),
            ))
            .getSingleOrNull();

    if (duplicated != null) {
      throw Exception('Danh mục này đã tồn tại');
    }

    await (_database.update(
      _database.categories,
    )..where((tbl) => tbl.id.equals(categoryId))).write(
      CategoriesCompanion(
        name: Value(trimmedName),
        type: Value(type),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archiveCategory(int categoryId) async {
    final category = await getCategoryById(categoryId);

    final activeCategoriesOfSameType = await getActiveCategories(
      type: category.type,
    );

    if (activeCategoriesOfSameType.length <= 1) {
      throw Exception('Phải giữ lại ít nhất 1 danh mục cho loại này');
    }

    await (_database.update(
      _database.categories,
    )..where((tbl) => tbl.id.equals(categoryId))).write(
      CategoriesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  String getCategoryTypeName(String type) {
    switch (type) {
      case 'income':
        return 'Thu nhập';
      case 'expense':
        return 'Chi tiêu';
      default:
        return 'Không xác định';
    }
  }
}
