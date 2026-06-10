import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

class AccountGroups extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get groupCode => text()();
  TextColumn get groupName => text()();
  IntColumn get baseGroupId => integer()();
  IntColumn get category => intEnum<AccountGroupCategory>()();
  DateTimeColumn get createdDate => dateTime()();
  DateTimeColumn get modifiedDate => dateTime().nullable()();
}

class Ledgers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ledgerCode => text().nullable()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get title => text()();
  IntColumn get accountGroupId => integer()();
}

class JournalEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get voucherNo => text()();
  DateTimeColumn get voucherDate => dateTime()();
  TextColumn get description => text().nullable()();
  TextColumn get referenceType => text().nullable()();
  IntColumn get referenceId => integer().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  TextColumn get createdByUserId => text().nullable()();
  DateTimeColumn get modifiedDate => dateTime().nullable()();
  TextColumn get modifiedByUserId => text().nullable()();
}

class JournalEntryDetails extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get journalEntryId => integer()();
  IntColumn get ledgerId => integer()();
  RealColumn get debitAmount => real()();
  RealColumn get creditAmount => real()();
  TextColumn get narration => text().nullable()();
}

class InvoicePayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get invoiceId => integer()();
  IntColumn get receiptVoucherId => integer()();
  IntColumn get customerId => integer()();
  RealColumn get amount => real()();
  DateTimeColumn get paymentDate => dateTime()();
  TextColumn get narration => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdByUserId => text().nullable()();
}
