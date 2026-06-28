import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'wallets_table.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get type => text()();

  RealColumn get amount => real()();

  IntColumn get categoryId => integer().references(Categories, #id)();

  IntColumn get walletId => integer().references(Wallets, #id)();

  TextColumn get note => text().nullable()();

  DateTimeColumn get transactionDate => dateTime()();

  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().nullable()();
}
