import 'package:drift/drift.dart';

class InventoryBatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  IntColumn get purchaseItemId => integer().nullable()();
  TextColumn get batchNo => text().nullable()();
  RealColumn get costRate => real()();
  RealColumn get originalQuantity => real()();
  RealColumn get remainingQuantity => real()();
  DateTimeColumn get receivedDate => dateTime()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class OpeningStocks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get quantity => real()();
  RealColumn get cost => real()();
  DateTimeColumn get openingDate => dateTime()();
  BoolColumn get isLocked => boolean().withDefault(const Constant(false))();
}

class StockAdjustments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get previousStock => real()();
  RealColumn get newStock => real()();
  RealColumn get difference => real()();
  TextColumn get reason => text()();
  DateTimeColumn get adjustmentDate => dateTime()();
  IntColumn get adjustedByUserId => integer().nullable()();
}
