import 'package:drift/drift.dart';

// ── Payment Vouchers ──

class PaymentVouchers extends Table {
  IntColumn get paymentVoucherId => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer()();
  TextColumn get voucherNo => text()();
  DateTimeColumn get voucherDate => dateTime()();
  TextColumn get paymentMethod => text().withDefault(const Constant('CASH'))();
  TextColumn get transactionType => text().withDefault(const Constant('Debit'))();
  IntColumn get paymentLedgerId => integer()();
  RealColumn get totalAmount => real()();
  TextColumn get remarks => text().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  TextColumn get createdByUserId => text().nullable()();
  DateTimeColumn get updatedDate => dateTime().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
}

class PaymentVoucherEntries extends Table {
  IntColumn get paymentVoucherEntryId => integer().autoIncrement()();
  IntColumn get paymentVoucherId => integer()();
  IntColumn get ledgerId => integer()();
  TextColumn get narration => text().nullable()();
  RealColumn get amount => real()();
}

// ── Receipt Vouchers ──

class ReceiptVouchers extends Table {
  IntColumn get receiptVoucherId => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer()();
  TextColumn get voucherNo => text()();
  DateTimeColumn get voucherDate => dateTime()();
  TextColumn get paymentMethod => text().withDefault(const Constant('CASH'))();
  TextColumn get transactionType => text().withDefault(const Constant('Debit'))();
  IntColumn get paymentLedgerId => integer()();
  RealColumn get totalAmount => real()();
  TextColumn get remarks => text().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  TextColumn get createdByUserId => text().nullable()();
  DateTimeColumn get updatedDate => dateTime().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
}

class ReceiptVoucherEntries extends Table {
  IntColumn get receiptVoucherEntryId => integer().autoIncrement()();
  IntColumn get receiptVoucherId => integer()();
  IntColumn get ledgerId => integer()();
  TextColumn get narration => text().nullable()();
  RealColumn get amount => real()();
}
