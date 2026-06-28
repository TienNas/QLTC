import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'transactions_table.dart';
import 'wallets_table.dart';

class Bills extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text().withLength(min: 1, max: 120)();

  RealColumn get amount => real()();

  DateTimeColumn get dueDate => dateTime()();

  IntColumn get categoryId => integer().references(Categories, #id)();

  IntColumn get walletId => integer().references(Wallets, #id)();

  TextColumn get note => text().nullable()();

  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();

  IntColumn get transactionId =>
      integer().nullable().references(Transactions, #id)();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().nullable()();
}
