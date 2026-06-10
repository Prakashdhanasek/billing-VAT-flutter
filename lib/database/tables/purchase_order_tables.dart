import 'package:drift/drift.dart';

class PurchaseOrderHeaders extends Table {
  IntColumn get purchaseOrderId => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get vendorId => integer()();
  TextColumn get orderNumber => text()();
  DateTimeColumn get orderDate => dateTime()();
  RealColumn get subTotal => real()();
  RealColumn get taxAmount => real()();
  RealColumn get discountAmount => real()();
  RealColumn get grandTotal => real()();
  TextColumn get paymentType => text().nullable()();
  TextColumn get taxType => text().nullable()();
  TextColumn get remarks => text().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  IntColumn get convertedToPurchaseId => integer().nullable()();
}

class PurchaseOrderItems extends Table {
  IntColumn get purchaseOrderItemId => integer().autoIncrement()();
  IntColumn get purchaseOrderId => integer()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  TextColumn get variantName => text().nullable()();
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
  BoolColumn get saleTaxInclusive => boolean().withDefault(const Constant(false))();
  BoolColumn get purchaseTaxInclusive => boolean().withDefault(const Constant(false))();
}
