import 'package:drift/drift.dart';

// ── Delivery Notes ──

class DeliveryNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get deliveryNoteId => text()();
  IntColumn get customerId => integer()();
  DateTimeColumn get date => dateTime()();
  TextColumn get remarks => text().nullable()();
}

class DeliveryNoteItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get deliveryNoteId => integer()();
  IntColumn get itemId => integer()();
  IntColumn get quantity => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}

// ── Receipt Notes ──

class ReceiptNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get rnNumber => text()();
  IntColumn get vendorId => integer()();
  DateTimeColumn get date => dateTime()();
  TextColumn get reference => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class ReceiptNoteItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get receiptNoteId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get receiptQty => real()();
  RealColumn get currentStock => real()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}
