import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get categoryCode => text()();
  TextColumn get categoryName => text()();
}

class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get itemCode => text()();
  TextColumn get barcode => text().nullable()();
  TextColumn get itemName => text()();
  IntColumn get categoryId => integer()();
  IntColumn get itemClass => intEnum<ItemClass>()();
  IntColumn get variantType => intEnum<VariantType>()();
  TextColumn get baseUnit => text().nullable()();
  BoolColumn get hasVariants => boolean().withDefault(const Constant(false))();
  RealColumn get purchaseRate => real()();
  RealColumn get salesRate => real()();
  RealColumn get mrp => real()();
  RealColumn get stock => real()();
  RealColumn get tax => real()();
  TextColumn get gstType => text()();
  TextColumn get hsnCode => text().nullable()();
  TextColumn get regionalName => text().nullable()();
  IntColumn get manufacturerId => integer().nullable()();
  BoolColumn get salesInclusive => boolean().withDefault(const Constant(false))();
  BoolColumn get purchaseInclusive => boolean().withDefault(const Constant(false))();
  TextColumn get unit => text().nullable()();
  RealColumn get netWeight => real().nullable()();
  TextColumn get rack => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  RealColumn get gstInSalesRate => real().nullable()();
  RealColumn get gstInPurchaseRate => real().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get serialNumberAvailable => boolean().withDefault(const Constant(false))();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
}

class ItemVariants extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer()();
  TextColumn get name => text()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  RealColumn get price => real().nullable()();
  RealColumn get mrp => real().nullable()();
  RealColumn get saleRate => real().nullable()();
  RealColumn get purchaseRate => real().nullable()();
  RealColumn get tax => real().nullable()();
  RealColumn get stock => real().withDefault(const Constant(0.0))();
  TextColumn get barcode => text().nullable()();
  RealColumn get gstInSalesRate => real().nullable()();
  RealColumn get gstInPurchaseRate => real().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get serialNumberAvailable => boolean().withDefault(const Constant(false))();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
}

class ItemOrderTypePrices extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId => integer()();
  IntColumn get orderTypeId => integer()();
  RealColumn get salesRate => real()();
  RealColumn get mrp => real()();
  RealColumn get tax => real()();
  TextColumn get gstType => text().nullable()();
  BoolColumn get salesInclusive => boolean().withDefault(const Constant(false))();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
}

class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get customersId => text().nullable()();
  TextColumn get mobileNumber => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get location => text().nullable()();
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  RealColumn get totalPurchases => real().withDefault(const Constant(0.0))();
  RealColumn get creditLimit => real().withDefault(const Constant(0.0))();
  RealColumn get openingBalance => real().withDefault(const Constant(0.0))();
  TextColumn get gstin => text().nullable()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get ledgerId => integer().nullable()();
  IntColumn get areaId => integer().nullable()();
}

/// Outbox table: stores item JSON payloads created offline, to be synced later.
class PendingItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get localItemId => integer()();
  TextColumn get jsonPayload => text()();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
}

class Vendors extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get vendorCode => text()();
  TextColumn get vendorName => text()();
  TextColumn get contactPerson => text().nullable()();
  TextColumn get mobileNumber => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get gstNumber => text().nullable()();
  TextColumn get address => text().nullable()();
  RealColumn get openingBalance => real().withDefault(const Constant(0.0))();
  RealColumn get currentBalance => real().withDefault(const Constant(0.0))();
  RealColumn get creditLimit => real().withDefault(const Constant(0.0))();
  TextColumn get bankName => text().nullable()();
  TextColumn get accountNumber => text().nullable()();
  TextColumn get ifscCode => text().nullable()();
  TextColumn get vendorType => text().nullable()();
  IntColumn get ledgerId => integer().nullable()();
}

class Manufacturers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get email => text().nullable()();
  TextColumn get phone => text().nullable()();
}

class Salesmen extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get salesmanId => text()();
  TextColumn get mobileNumber => text().nullable()();
  TextColumn get email => text().nullable()();
  RealColumn get totalSales => real().withDefault(const Constant(0.0))();
  RealColumn get commission => real().withDefault(const Constant(0.0))();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
}

class OrderTypes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get storeId => integer().nullable()();
}

class Areas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get areaName => text()();
  IntColumn get storeId => integer().nullable()();
}
