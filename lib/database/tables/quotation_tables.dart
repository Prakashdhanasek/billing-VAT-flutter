import 'package:drift/drift.dart';

class QuotationHeaders extends Table {
  IntColumn get quotationId => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get quotationNo => text()();
  DateTimeColumn get quotationDate => dateTime()();
  RealColumn get subTotal => real()();
  RealColumn get taxAmount => real()();
  RealColumn get grandTotal => real()();
  TextColumn get remarks => text().nullable()();
  DateTimeColumn get createdDate => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get createdByUserId => text().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
  BoolColumn get isConvertedToSale => boolean().withDefault(const Constant(false))();
  IntColumn get convertedSaleId => integer().nullable()();
  DateTimeColumn get convertedAt => dateTime().nullable()();
}

class QuotationItems extends Table {
  IntColumn get quotationItemId => integer().autoIncrement()();
  IntColumn get quotationId => integer()();
  IntColumn get itemId => integer()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get tax => real()();
  RealColumn get amount => real()();
}

/// Outbox table: stores quotation JSON payloads created offline, to be synced later.
class PendingQuotations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get localQuotationId => integer()();
  TextColumn get jsonPayload => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
}
