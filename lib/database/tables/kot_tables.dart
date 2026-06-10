import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

class KotHeaders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kotNo => text()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get customerName => text()();
  IntColumn get orderTypeId => integer().nullable()();
  TextColumn get tableNo => text().nullable()();
  TextColumn get kotNote => text().nullable()();
  TextColumn get taxType => text().nullable()();
  RealColumn get subtotal => real()();
  RealColumn get tax => real()();
  RealColumn get total => real()();
  RealColumn get invoiceDiscountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  IntColumn get status => intEnum<KotStatus>()();
  TextColumn get paymentMethod => text().nullable()();
  IntColumn get paymentStatus => intEnum<PaymentStatus>()();
  RealColumn get cashGiven => real().withDefault(const Constant(0.0))();
  RealColumn get balanceGiven => real().withDefault(const Constant(0.0))();
  IntColumn get salesHeaderId => integer().nullable()();
  DateTimeColumn get billDates => dateTime().nullable()();
  TextColumn get createdByUserId => text().nullable()();
  BoolColumn get generateBillStatus => boolean().withDefault(const Constant(false))();
  IntColumn get mergedIntoKotId => integer().nullable()();
  TextColumn get invoiceStatus => text().withDefault(const Constant('individual'))();
  TextColumn get takeawayStatus => text().withDefault(const Constant('Pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class KotItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kotHeaderId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get discountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get taxPercent => real().withDefault(const Constant(0.0))();
  RealColumn get tax => real()();
  RealColumn get amount => real()();
  TextColumn get gstType => text().nullable()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  TextColumn get variantName => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get kotBatch => text().nullable()();
  IntColumn get status => intEnum<KotItemStatus>()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get cancelledQuantity => real().withDefault(const Constant(0.0))();
  TextColumn get cancelReason => text().nullable()();
}
