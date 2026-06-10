import 'package:drift/drift.dart';

class DayEndClosings extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get closingDate => dateTime()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer()();
  RealColumn get netCashOnHand => real()();
  IntColumn get transferLedgerId => integer().nullable()();
  TextColumn get transferLedgerName => text().nullable()();
  RealColumn get transferAmount => real()();
  RealColumn get remainingCash => real()();
  IntColumn get paymentVoucherId => integer().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get closedByUserId => text().nullable()();
  TextColumn get closedByName => text().nullable()();
  DateTimeColumn get closedAt => dateTime()();
  RealColumn get openingCash => real()();
  RealColumn get totalSalesCash => real()();
  RealColumn get totalReturnsCash => real()();
  RealColumn get totalPurchasesCash => real()();
  RealColumn get totalPurchaseReturnsCash => real()();
  RealColumn get totalReceiptsCash => real()();
  RealColumn get totalPaymentsCash => real()();
  TextColumn get status => text().withDefault(const Constant('Closed'))();
}

class ImportHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get branchIds => text().withDefault(const Constant(''))();
  IntColumn get totalRows => integer()();
  IntColumn get imported => integer()();
  IntColumn get skipped => integer()();
  IntColumn get errors => integer()();
  TextColumn get source => text().withDefault(const Constant('json'))();
  TextColumn get fileName => text().nullable()();
  DateTimeColumn get importedAt => dateTime()();
}
