import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

class CakeOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderNo => text()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get customerName => text()();
  TextColumn get customerPhone => text()();
  DateTimeColumn get orderDate => dateTime()();
  DateTimeColumn get deliveryDate => dateTime()();
  TextColumn get deliveryTime => text().nullable()();
  RealColumn get totalAmount => real()();
  RealColumn get advanceAmount => real()();
  RealColumn get balanceAmount => real()();
  TextColumn get advancePaymentMethod => text().nullable()();
  TextColumn get remarks => text().nullable()();
  IntColumn get status => intEnum<CakeOrderStatus>()();
  IntColumn get salesHeaderId => integer().nullable()();
  TextColumn get createdByUserId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class CakeOrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cakeOrderId => integer()();
  IntColumn get itemId => integer().nullable()();
  TextColumn get cakeName => text()();
  TextColumn get cakeFlavour => text().nullable()();
  TextColumn get weight => text()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get rate => real()();
  RealColumn get customizationCharge => real().withDefault(const Constant(0.0))();
  RealColumn get amount => real()();
  TextColumn get remarks => text().nullable()();
  TextColumn get cakeDesign => text().nullable()();
  TextColumn get customizationDetails => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
}
