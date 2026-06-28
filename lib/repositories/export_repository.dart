import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/local/app_database.dart';

class ExportRepository {
  ExportRepository(this._database);

  final AppDatabase _database;

  Future<File> exportTransactionsToCsv({
    DateTime? startDate,
    DateTime? endDate,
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

    final buffer = StringBuffer();

    // UTF-8 BOM để Excel đọc tiếng Việt tốt hơn.
    buffer.write('\uFEFF');

    buffer.writeln(
      [
        'ID',
        'Loại giao dịch',
        'Số tiền',
        'Danh mục',
        'Ví tiền',
        'Ngày giao dịch',
        'Ghi chú',
        'Ngày tạo',
      ].map(_csvCell).join(','),
    );

    for (final row in rows) {
      final transaction = row.readTable(_database.transactions);
      final category = row.readTable(_database.categories);
      final wallet = row.readTable(_database.wallets);

      buffer.writeln(
        [
          transaction.id.toString(),
          transaction.type == 'income' ? 'Thu nhập' : 'Chi tiêu',
          transaction.amount.round().toString(),
          category.name,
          wallet.name,
          _formatDate(transaction.transactionDate),
          transaction.note ?? '',
          _formatDateTime(transaction.createdAt),
        ].map(_csvCell).join(','),
      );
    }

    final directory = await getApplicationDocumentsDirectory();
    final now = DateTime.now();

    final fileName =
        'vi_xanh_giao_dich_${now.year}${_twoDigits(now.month)}${_twoDigits(now.day)}_${_twoDigits(now.hour)}${_twoDigits(now.minute)}${_twoDigits(now.second)}.csv';

    final file = File(p.join(directory.path, fileName));

    return file.writeAsString(buffer.toString());
  }

  String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }
}
