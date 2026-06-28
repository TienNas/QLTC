import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class RecentTransactionItem {
  const RecentTransactionItem({
    required this.transaction,
    required this.categoryName,
    required this.walletName,
  });

  final Transaction transaction;
  final String categoryName;
  final String walletName;
}

class TransactionListItem {
  const TransactionListItem({
    required this.transaction,
    required this.categoryName,
    required this.walletName,
  });

  final Transaction transaction;
  final String categoryName;
  final String walletName;
}

class TransactionRepository {
  TransactionRepository(this._database);

  final AppDatabase _database;

  Future<List<Wallet>> getActiveWallets() {
    return (_database.select(_database.wallets)
          ..where((tbl) => tbl.isArchived.equals(false))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<List<Category>> getCategoriesByType(String type) {
    return (_database.select(_database.categories)
          ..where((tbl) => tbl.type.equals(type) & tbl.isArchived.equals(false))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<void> addTransaction({
    required String type,
    required double amount,
    required int categoryId,
    required int walletId,
    required DateTime transactionDate,
    String? note,
  }) async {
    if (amount <= 0) {
      throw Exception('Số tiền phải lớn hơn 0');
    }

    if (type != 'income' && type != 'expense') {
      throw Exception('Loại giao dịch không hợp lệ');
    }

    await _database.transaction(() async {
      await _applyTransactionToWallet(
        type: type,
        amount: amount,
        walletId: walletId,
      );

      await _database
          .into(_database.transactions)
          .insert(
            TransactionsCompanion.insert(
              type: type,
              amount: amount,
              categoryId: categoryId,
              walletId: walletId,
              transactionDate: transactionDate,
              note: Value(note),
            ),
          );
    });
  }

  Future<void> updateTransaction({
    required int transactionId,
    required String type,
    required double amount,
    required int categoryId,
    required int walletId,
    required DateTime transactionDate,
    String? note,
  }) async {
    if (amount <= 0) {
      throw Exception('Số tiền phải lớn hơn 0');
    }

    if (type != 'income' && type != 'expense') {
      throw Exception('Loại giao dịch không hợp lệ');
    }

    await _database.transaction(() async {
      final oldTransaction = await (_database.select(
        _database.transactions,
      )..where((tbl) => tbl.id.equals(transactionId))).getSingle();

      if (oldTransaction.isDeleted) {
        throw Exception('Giao dịch đã bị xóa');
      }

      await _rollbackTransactionFromWallet(oldTransaction);

      await _applyTransactionToWallet(
        type: type,
        amount: amount,
        walletId: walletId,
      );

      await (_database.update(
        _database.transactions,
      )..where((tbl) => tbl.id.equals(transactionId))).write(
        TransactionsCompanion(
          type: Value(type),
          amount: Value(amount),
          categoryId: Value(categoryId),
          walletId: Value(walletId),
          transactionDate: Value(transactionDate),
          note: Value(note),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> deleteTransaction(int transactionId) async {
    await _database.transaction(() async {
      final transaction = await (_database.select(
        _database.transactions,
      )..where((tbl) => tbl.id.equals(transactionId))).getSingle();

      if (transaction.isDeleted) return;

      await _rollbackTransactionFromWallet(transaction);

      await (_database.update(
        _database.transactions,
      )..where((tbl) => tbl.id.equals(transactionId))).write(
        TransactionsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<TransactionListItem> getTransactionDetail(int transactionId) async {
    final query =
        _database.select(_database.transactions).join([
          innerJoin(
            _database.categories,
            _database.categories.id.equalsExp(
              _database.transactions.categoryId,
            ),
          ),
          innerJoin(
            _database.wallets,
            _database.wallets.id.equalsExp(_database.transactions.walletId),
          ),
        ])..where(
          _database.transactions.id.equals(transactionId) &
              _database.transactions.isDeleted.equals(false),
        );

    final row = await query.getSingle();

    final transaction = row.readTable(_database.transactions);
    final category = row.readTable(_database.categories);
    final wallet = row.readTable(_database.wallets);

    return TransactionListItem(
      transaction: transaction,
      categoryName: category.name,
      walletName: wallet.name,
    );
  }

  Future<double> getMonthlyTotalByType({
    required String type,
    required DateTime month,
  }) async {
    final startDate = DateTime(month.year, month.month, 1);
    final endDate = DateTime(month.year, month.month + 1, 1);

    final transactions =
        await (_database.select(_database.transactions)..where(
              (tbl) =>
                  tbl.type.equals(type) &
                  tbl.isDeleted.equals(false) &
                  tbl.transactionDate.isBiggerOrEqualValue(startDate) &
                  tbl.transactionDate.isSmallerThanValue(endDate),
            ))
            .get();

    return transactions.fold<double>(
      0,
      (total, transaction) => total + transaction.amount,
    );
  }

  Future<double> getTotalWalletBalance() async {
    final wallets = await getActiveWallets();

    return wallets.fold<double>(
      0,
      (total, wallet) => total + wallet.currentBalance,
    );
  }

  Future<List<RecentTransactionItem>> getRecentTransactions({
    int limit = 5,
  }) async {
    final query =
        _database.select(_database.transactions).join([
            innerJoin(
              _database.categories,
              _database.categories.id.equalsExp(
                _database.transactions.categoryId,
              ),
            ),
            innerJoin(
              _database.wallets,
              _database.wallets.id.equalsExp(_database.transactions.walletId),
            ),
          ])
          ..where(_database.transactions.isDeleted.equals(false))
          ..orderBy([
            OrderingTerm(
              expression: _database.transactions.transactionDate,
              mode: OrderingMode.desc,
            ),
            OrderingTerm(
              expression: _database.transactions.id,
              mode: OrderingMode.desc,
            ),
          ])
          ..limit(limit);

    final rows = await query.get();

    return rows.map((row) {
      final transaction = row.readTable(_database.transactions);
      final category = row.readTable(_database.categories);
      final wallet = row.readTable(_database.wallets);

      return RecentTransactionItem(
        transaction: transaction,
        categoryName: category.name,
        walletName: wallet.name,
      );
    }).toList();
  }

  Future<List<TransactionListItem>> getTransactions({
    String? type,
    DateTime? startDate,
    DateTime? endDate,
    String? keyword,
  }) async {
    final query = _database.select(_database.transactions).join([
      innerJoin(
        _database.categories,
        _database.categories.id.equalsExp(_database.transactions.categoryId),
      ),
      innerJoin(
        _database.wallets,
        _database.wallets.id.equalsExp(_database.transactions.walletId),
      ),
    ]);

    query.where(_database.transactions.isDeleted.equals(false));

    if (type != null) {
      query.where(_database.transactions.type.equals(type));
    }

    if (startDate != null) {
      query.where(
        _database.transactions.transactionDate.isBiggerOrEqualValue(startDate),
      );
    }

    if (endDate != null) {
      query.where(
        _database.transactions.transactionDate.isSmallerThanValue(endDate),
      );
    }

    query.orderBy([
      OrderingTerm(
        expression: _database.transactions.transactionDate,
        mode: OrderingMode.desc,
      ),
      OrderingTerm(
        expression: _database.transactions.id,
        mode: OrderingMode.desc,
      ),
    ]);

    final rows = await query.get();

    final items = rows.map((row) {
      final transaction = row.readTable(_database.transactions);
      final category = row.readTable(_database.categories);
      final wallet = row.readTable(_database.wallets);

      return TransactionListItem(
        transaction: transaction,
        categoryName: category.name,
        walletName: wallet.name,
      );
    }).toList();

    final cleanKeyword = keyword?.trim().toLowerCase();

    if (cleanKeyword == null || cleanKeyword.isEmpty) {
      return items;
    }

    return items.where((item) {
      final transaction = item.transaction;

      final searchableText = [
        item.categoryName,
        item.walletName,
        transaction.note ?? '',
        transaction.type == 'income' ? 'thu nhập' : 'chi tiêu',
        transaction.amount.round().toString(),
      ].join(' ').toLowerCase();

      return searchableText.contains(cleanKeyword);
    }).toList();
  }

  Future<void> _applyTransactionToWallet({
    required String type,
    required double amount,
    required int walletId,
  }) async {
    final wallet = await (_database.select(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(walletId))).getSingle();

    final newBalance = type == 'income'
        ? wallet.currentBalance + amount
        : wallet.currentBalance - amount;

    await (_database.update(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(walletId))).write(
      WalletsCompanion(
        currentBalance: Value(newBalance),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _rollbackTransactionFromWallet(Transaction transaction) async {
    final wallet = await (_database.select(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(transaction.walletId))).getSingle();

    final rollbackBalance = transaction.type == 'income'
        ? wallet.currentBalance - transaction.amount
        : wallet.currentBalance + transaction.amount;

    await (_database.update(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(transaction.walletId))).write(
      WalletsCompanion(
        currentBalance: Value(rollbackBalance),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
