import 'package:drift/drift.dart';

class HeldCarts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get reference => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get heldByUserId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
}

class HeldCartItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get heldCartId => integer()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get discountPercent => real().nullable()();
  RealColumn get tax => real()();
  RealColumn get amount => real()();
  TextColumn get gstType => text().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
}
