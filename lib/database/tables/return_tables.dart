import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

// ── Sales Returns ──

class SalesReturns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get returnNumber => text()();
  DateTimeColumn get returnDate => dateTime()();
  IntColumn get customerId => integer()();
  IntColumn get invoiceId => integer().nullable()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get tax => real()();
  IntColumn get refundMethod => intEnum<RefundMethod>()();
  TextColumn get reason => text().nullable()();
  TextColumn get remarks => text().nullable()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class SalesReturnHeaders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get returnNumber => text()();
  DateTimeColumn get returnDate => dateTime()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get customerName => text().nullable()();
  IntColumn get invoiceId => integer().nullable()();
  TextColumn get billNo => text().nullable()();
  IntColumn get refundMethod => intEnum<RefundMethod>()();
  RealColumn get totalAmount => real()();
  RealColumn get taxableAmount => real()();
  RealColumn get cgstAmount => real()();
  RealColumn get sgstAmount => real()();
  RealColumn get igstAmount => real()();
  RealColumn get discount => real()();
  RealColumn get roundOff => real()();
  TextColumn get taxType => text().nullable()();
  TextColumn get createdByUserId => text().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class SalesReturnItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salesReturnHeaderId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get tax => real()();
  RealColumn get amount => real()();
  RealColumn get costRate => real().withDefault(const Constant(0.0))();
  TextColumn get reason => text().nullable()();
  TextColumn get remarks => text().nullable()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}

/// Outbox table: stores sales return JSON payloads created offline, to be synced later.
class PendingSalesReturns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get localHeaderId => integer()();
  TextColumn get jsonPayload => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
}

// ── Purchase Returns ──

class PurchaseReturns extends Table {
  IntColumn get purchaseReturnId => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get purchaseId => integer()();
  TextColumn get returnNumber => text()();
  DateTimeColumn get returnDate => dateTime()();
  IntColumn get vendorId => integer()();
  RealColumn get subTotal => real()();
  RealColumn get taxAmount => real()();
  RealColumn get grandTotal => real()();
  TextColumn get reason => text().nullable()();
  TextColumn get remarks => text().nullable()();
  TextColumn get paymentType => text().withDefault(const Constant('Cash'))();
  TextColumn get taxType => text().withDefault(const Constant('GST'))();
  DateTimeColumn get createdDate => dateTime()();
}

class PurchaseReturnItems extends Table {
  IntColumn get purchaseReturnItemId => integer().autoIncrement()();
  IntColumn get purchaseReturnId => integer()();
  IntColumn get purchaseItemId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get taxPercent => real()();
  RealColumn get taxAmount => real()();
  RealColumn get discountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get discountAmount => real().withDefault(const Constant(0.0))();
  RealColumn get lineTotal => real()();
  TextColumn get reason => text().nullable()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}
