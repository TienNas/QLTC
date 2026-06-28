import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class BillListItem {
  const BillListItem({
    required this.bill,
    required this.categoryName,
    required this.walletName,
  });

  final Bill bill;
  final String categoryName;
  final String walletName;

  bool get isOverdue {
    if (bill.isPaid) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
      bill.dueDate.year,
      bill.dueDate.month,
      bill.dueDate.day,
    );

    return dueDay.isBefore(today);
  }

  bool get isDueSoon {
    if (bill.isPaid || isOverdue) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
      bill.dueDate.year,
      bill.dueDate.month,
      bill.dueDate.day,
    );

    final difference = dueDay.difference(today).inDays;

    return difference >= 0 && difference <= 3;
  }
}

class BillRepository {
  BillRepository(this._database);

  final AppDatabase _database;

  Future<List<Category>> getExpenseCategories() {
    return (_database.select(_database.categories)
          ..where(
            (tbl) => tbl.type.equals('expense') & tbl.isArchived.equals(false),
          )
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
        .get();
  }

  Future<List<Wallet>> getActiveWallets() {
    return (_database.select(_database.wallets)
          ..where((tbl) => tbl.isArchived.equals(false))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<void> createBill({
    required String title,
    required double amount,
    required DateTime dueDate,
    required int categoryId,
    required int walletId,
    String? note,
  }) async {
    final cleanTitle = title.trim();

    if (cleanTitle.isEmpty) {
      throw Exception('Tên hóa đơn không được để trống');
    }

    if (amount <= 0) {
      throw Exception('Số tiền hóa đơn phải lớn hơn 0');
    }

    await _database
        .into(_database.bills)
        .insert(
          BillsCompanion.insert(
            title: cleanTitle,
            amount: amount,
            dueDate: dueDate,
            categoryId: categoryId,
            walletId: walletId,
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
          ),
        );
  }

  Future<List<BillListItem>> getBillsByMonth({required DateTime month}) async {
    final startDate = DateTime(month.year, month.month, 1);
    final endDate = DateTime(month.year, month.month + 1, 1);

    final query =
        _database.select(_database.bills).join([
            innerJoin(
              _database.categories,
              _database.categories.id.equalsExp(_database.bills.categoryId),
            ),
            innerJoin(
              _database.wallets,
              _database.wallets.id.equalsExp(_database.bills.walletId),
            ),
          ])
          ..where(
            _database.bills.isDeleted.equals(false) &
                _database.bills.dueDate.isBiggerOrEqualValue(startDate) &
                _database.bills.dueDate.isSmallerThanValue(endDate),
          )
          ..orderBy([
            OrderingTerm(
              expression: _database.bills.isPaid,
              mode: OrderingMode.asc,
            ),
            OrderingTerm(
              expression: _database.bills.dueDate,
              mode: OrderingMode.asc,
            ),
          ]);

    final rows = await query.get();

    return rows.map((row) {
      final bill = row.readTable(_database.bills);
      final category = row.readTable(_database.categories);
      final wallet = row.readTable(_database.wallets);

      return BillListItem(
        bill: bill,
        categoryName: category.name,
        walletName: wallet.name,
      );
    }).toList();
  }

  Future<void> markBillAsPaid(int billId) async {
    await _database.transaction(() async {
      final bill = await (_database.select(
        _database.bills,
      )..where((tbl) => tbl.id.equals(billId))).getSingle();

      if (bill.isDeleted) {
        throw Exception('Hóa đơn đã bị xóa');
      }

      if (bill.isPaid) {
        throw Exception('Hóa đơn đã được thanh toán');
      }

      final wallet = await (_database.select(
        _database.wallets,
      )..where((tbl) => tbl.id.equals(bill.walletId))).getSingle();

      final newBalance = wallet.currentBalance - bill.amount;

      await (_database.update(
        _database.wallets,
      )..where((tbl) => tbl.id.equals(bill.walletId))).write(
        WalletsCompanion(
          currentBalance: Value(newBalance),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final transactionId = await _database
          .into(_database.transactions)
          .insert(
            TransactionsCompanion.insert(
              type: 'expense',
              amount: bill.amount,
              categoryId: bill.categoryId,
              walletId: bill.walletId,
              transactionDate: DateTime.now(),
              note: Value(
                bill.note == null || bill.note!.trim().isEmpty
                    ? 'Thanh toán hóa đơn: ${bill.title}'
                    : 'Thanh toán hóa đơn: ${bill.title}\nGhi chú: ${bill.note}',
              ),
            ),
          );

      await (_database.update(
        _database.bills,
      )..where((tbl) => tbl.id.equals(billId))).write(
        BillsCompanion(
          isPaid: const Value(true),
          transactionId: Value(transactionId),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> deleteBill(int billId) async {
    await (_database.update(
      _database.bills,
    )..where((tbl) => tbl.id.equals(billId))).write(
      BillsCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
