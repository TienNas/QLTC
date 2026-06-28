import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class MonthlyReportData {
  const MonthlyReportData({
    required this.totalIncome,
    required this.totalExpense,
    required this.categorySpendings,
    required this.dailyExpenses,
  });

  final double totalIncome;
  final double totalExpense;
  final List<CategorySpendingItem> categorySpendings;
  final List<DailyExpenseItem> dailyExpenses;

  double get netAmount => totalIncome - totalExpense;

  bool get isEmpty => totalIncome == 0 && totalExpense == 0;
}

class CategorySpendingItem {
  const CategorySpendingItem({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.percentage,
  });

  final int categoryId;
  final String categoryName;
  final double amount;
  final double percentage;
}

class DailyExpenseItem {
  const DailyExpenseItem({required this.day, required this.amount});

  final int day;
  final double amount;
}

class ReportRepository {
  ReportRepository(this._database);

  final AppDatabase _database;

  Future<MonthlyReportData> getMonthlyReport({required DateTime month}) async {
    final startDate = DateTime(month.year, month.month, 1);
    final endDate = DateTime(month.year, month.month + 1, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final query =
        _database.select(_database.transactions).join([
          innerJoin(
            _database.categories,
            _database.categories.id.equalsExp(
              _database.transactions.categoryId,
            ),
          ),
        ])..where(
          _database.transactions.isDeleted.equals(false) &
              _database.transactions.transactionDate.isBiggerOrEqualValue(
                startDate,
              ) &
              _database.transactions.transactionDate.isSmallerThanValue(
                endDate,
              ),
        );

    final rows = await query.get();

    double totalIncome = 0;
    double totalExpense = 0;

    final categoryTotals = <int, _CategoryTotal>{};
    final dailyTotals = <int, double>{
      for (int day = 1; day <= daysInMonth; day++) day: 0,
    };

    for (final row in rows) {
      final transaction = row.readTable(_database.transactions);
      final category = row.readTable(_database.categories);

      if (transaction.type == 'income') {
        totalIncome += transaction.amount;
      }

      if (transaction.type == 'expense') {
        totalExpense += transaction.amount;

        dailyTotals[transaction.transactionDate.day] =
            (dailyTotals[transaction.transactionDate.day] ?? 0) +
            transaction.amount;

        final current = categoryTotals[category.id];

        if (current == null) {
          categoryTotals[category.id] = _CategoryTotal(
            categoryId: category.id,
            categoryName: category.name,
            amount: transaction.amount,
          );
        } else {
          current.amount += transaction.amount;
        }
      }
    }

    final categorySpendings = categoryTotals.values.map((item) {
      final percentage = totalExpense <= 0 ? 0.0 : item.amount / totalExpense;

      return CategorySpendingItem(
        categoryId: item.categoryId,
        categoryName: item.categoryName,
        amount: item.amount,
        percentage: percentage,
      );
    }).toList()..sort((a, b) => b.amount.compareTo(a.amount));

    final dailyExpenses = dailyTotals.entries.map((entry) {
      return DailyExpenseItem(day: entry.key, amount: entry.value);
    }).toList();

    return MonthlyReportData(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      categorySpendings: categorySpendings,
      dailyExpenses: dailyExpenses,
    );
  }
}

class _CategoryTotal {
  _CategoryTotal({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
  });

  final int categoryId;
  final String categoryName;
  double amount;
}
