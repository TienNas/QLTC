import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class BudgetOverviewItem {
  const BudgetOverviewItem({
    required this.budget,
    required this.categoryName,
    required this.spentAmount,
  });

  final Budget budget;
  final String categoryName;
  final double spentAmount;

  double get remainingAmount => budget.amountLimit - spentAmount;

  double get progress {
    if (budget.amountLimit <= 0) return 0;
    return spentAmount / budget.amountLimit;
  }

  bool get isNearLimit => progress >= 0.8 && progress < 1;

  bool get isExceeded => progress >= 1;
}

class BudgetRepository {
  BudgetRepository(this._database);

  final AppDatabase _database;

  Future<List<Category>> getExpenseCategories() {
    return (_database.select(_database.categories)
          ..where(
            (tbl) => tbl.type.equals('expense') & tbl.isArchived.equals(false),
          )
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
        .get();
  }

  Future<void> createBudget({
    required int categoryId,
    required DateTime month,
    required double amountLimit,
  }) async {
    if (amountLimit <= 0) {
      throw Exception('Ngân sách phải lớn hơn 0');
    }

    final yearValue = month.year;
    final monthValue = month.month;

    final duplicated =
        await (_database.select(_database.budgets)..where(
              (tbl) =>
                  tbl.categoryId.equals(categoryId) &
                  tbl.year.equals(yearValue) &
                  tbl.month.equals(monthValue) &
                  tbl.isDeleted.equals(false),
            ))
            .getSingleOrNull();

    if (duplicated != null) {
      throw Exception('Danh mục này đã có ngân sách trong tháng đã chọn');
    }

    await _database
        .into(_database.budgets)
        .insert(
          BudgetsCompanion.insert(
            categoryId: categoryId,
            year: yearValue,
            month: monthValue,
            amountLimit: amountLimit,
          ),
        );
  }

  Future<List<BudgetOverviewItem>> getBudgetOverview({
    required DateTime month,
  }) async {
    final yearValue = month.year;
    final monthValue = month.month;

    final query =
        _database.select(_database.budgets).join([
            innerJoin(
              _database.categories,
              _database.categories.id.equalsExp(_database.budgets.categoryId),
            ),
          ])
          ..where(
            _database.budgets.year.equals(yearValue) &
                _database.budgets.month.equals(monthValue) &
                _database.budgets.isDeleted.equals(false),
          )
          ..orderBy([
            OrderingTerm(
              expression: _database.categories.name,
              mode: OrderingMode.asc,
            ),
          ]);

    final rows = await query.get();
    final result = <BudgetOverviewItem>[];

    final startDate = DateTime(yearValue, monthValue, 1);
    final endDate = DateTime(yearValue, monthValue + 1, 1);

    for (final row in rows) {
      final budget = row.readTable(_database.budgets);
      final category = row.readTable(_database.categories);

      final transactions =
          await (_database.select(_database.transactions)..where(
                (tbl) =>
                    tbl.categoryId.equals(budget.categoryId) &
                    tbl.type.equals('expense') &
                    tbl.isDeleted.equals(false) &
                    tbl.transactionDate.isBiggerOrEqualValue(startDate) &
                    tbl.transactionDate.isSmallerThanValue(endDate),
              ))
              .get();

      final spentAmount = transactions.fold<double>(
        0,
        (total, transaction) => total + transaction.amount,
      );

      result.add(
        BudgetOverviewItem(
          budget: budget,
          categoryName: category.name,
          spentAmount: spentAmount,
        ),
      );
    }

    return result;
  }

  Future<void> deleteBudget(int budgetId) async {
    await (_database.update(
      _database.budgets,
    )..where((tbl) => tbl.id.equals(budgetId))).write(
      BudgetsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
