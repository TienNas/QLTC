import 'package:drift/drift.dart';

import '../data/local/app_database.dart';

class WalletRepository {
  WalletRepository(this._database);

  final AppDatabase _database;

  Future<List<Wallet>> getActiveWallets() {
    return (_database.select(_database.wallets)
          ..where((tbl) => tbl.isArchived.equals(false))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<Wallet> getWalletById(int walletId) {
    return (_database.select(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(walletId))).getSingle();
  }

  Future<void> createWallet({
    required String name,
    required String type,
    required double initialBalance,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Tên ví không được để trống');
    }

    final duplicated =
        await (_database.select(_database.wallets)..where(
              (tbl) =>
                  tbl.name.equals(trimmedName) & tbl.isArchived.equals(false),
            ))
            .getSingleOrNull();

    if (duplicated != null) {
      throw Exception('Tên ví này đã tồn tại');
    }

    await _database
        .into(_database.wallets)
        .insert(
          WalletsCompanion.insert(
            name: trimmedName,
            type: Value(type),
            initialBalance: Value(initialBalance),
            currentBalance: Value(initialBalance),
            isArchived: const Value(false),
          ),
        );
  }

  Future<void> updateWallet({
    required int walletId,
    required String name,
    required String type,
  }) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Tên ví không được để trống');
    }

    final duplicated =
        await (_database.select(_database.wallets)..where(
              (tbl) =>
                  tbl.name.equals(trimmedName) &
                  tbl.id.equals(walletId).not() &
                  tbl.isArchived.equals(false),
            ))
            .getSingleOrNull();

    if (duplicated != null) {
      throw Exception('Tên ví này đã tồn tại');
    }

    await (_database.update(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(walletId))).write(
      WalletsCompanion(
        name: Value(trimmedName),
        type: Value(type),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archiveWallet(int walletId) async {
    final activeWallets = await getActiveWallets();

    if (activeWallets.length <= 1) {
      throw Exception('Phải giữ lại ít nhất 1 ví để ghi nhận giao dịch');
    }

    final wallet = await getWalletById(walletId);

    if (wallet.currentBalance != 0) {
      throw Exception('Chỉ nên ẩn ví khi số dư ví bằng 0đ');
    }

    await (_database.update(
      _database.wallets,
    )..where((tbl) => tbl.id.equals(walletId))).write(
      WalletsCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  String getWalletTypeName(String type) {
    switch (type) {
      case 'cash':
        return 'Tiền mặt';
      case 'bank':
        return 'Tài khoản ngân hàng';
      case 'e_wallet':
        return 'Ví điện tử';
      case 'saving':
        return 'Tiết kiệm';
      default:
        return 'Khác';
    }
  }
}
