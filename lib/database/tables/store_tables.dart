import 'package:drift/drift.dart';

class Stores extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get adminId => text()();
  TextColumn get storeName => text()();
  TextColumn get businessType => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get state => text()();
  TextColumn get gstin => text().nullable()();
  TextColumn get logo => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class Branches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get adminId => text().nullable()();
  TextColumn get branchName => text().nullable()();
  TextColumn get branchCode => text().nullable()();
  TextColumn get branchType => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get state => text().nullable()();
  TextColumn get pincode => text().nullable()();
  TextColumn get regionalLanguage => text().nullable()();
  TextColumn get invoicePrefix => text().nullable()();
  IntColumn get invoiceLastNumber => integer().withDefault(const Constant(0))();
  TextColumn get localSalesInvoicePrefix => text().nullable()();
  IntColumn get localSalesInvoiceLastNumber => integer().withDefault(const Constant(0))();
  IntColumn get tableCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class BranchTables extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get branchId => integer()();
  TextColumn get tableNo => text()();
  TextColumn get tableDisplayName => text()();
  TextColumn get tableType => text().withDefault(const Constant('Dine in'))();
}

class StoreUsers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}
