import 'package:drift/drift.dart';

class PurchaseHeaders extends Table {
  IntColumn get purchaseId => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get vendorId => integer()();
  TextColumn get invoiceNumber => text()();
  DateTimeColumn get invoiceDate => dateTime()();
  RealColumn get subTotal => real()();
  RealColumn get taxAmount => real()();
  RealColumn get discountAmount => real()();
  RealColumn get grandTotal => real()();
  RealColumn get returnedQuantityTotal => real().withDefault(const Constant(0.0))();
  TextColumn get paymentType => text()();
  TextColumn get taxType => text().withDefault(const Constant('GST'))();
  TextColumn get remarks => text().nullable()();
  TextColumn get createdByUserId => text().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class PurchaseItems extends Table {
  IntColumn get purchaseItemId => integer().autoIncrement()();
  IntColumn get purchaseId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get saleRate => real()();
  RealColumn get mrp => real()();
  RealColumn get cost => real()();
  RealColumn get costInc => real()();
  RealColumn get gross => real()();
  RealColumn get taxPercent => real()();
  RealColumn get taxAmount => real()();
  RealColumn get discountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get discountAmount => real().withDefault(const Constant(0.0))();
  RealColumn get lineTotal => real()();
  TextColumn get batchNo => text().nullable()();
  DateTimeColumn get receivedDate => dateTime().nullable()();
  BoolColumn get saleTaxInclusive => boolean().withDefault(const Constant(false))();
  BoolColumn get purchaseTaxInclusive => boolean().withDefault(const Constant(false))();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}

/// Outbox table: stores purchase JSON payloads created offline, to be synced later.
class PendingPurchases extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jsonPayload => text()(); // Full request body as JSON string
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
}
