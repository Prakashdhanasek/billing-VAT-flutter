import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';

class SalesHeaders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  TextColumn get paymentMethod => text().nullable()();
  RealColumn get subtotal => real().nullable()();
  RealColumn get tax => real().nullable()();
  RealColumn get total => real().nullable()();
  TextColumn get taxType => text().nullable()();
  RealColumn get cgstAmount => real().nullable()();
  RealColumn get sgstAmount => real().nullable()();
  RealColumn get igstAmount => real().nullable()();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get invoiceDiscountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get roundOff => real().withDefault(const Constant(0.0))();
  RealColumn get cashDiscount => real().withDefault(const Constant(0.0))();
  RealColumn get cashGiven => real().withDefault(const Constant(0.0))();
  RealColumn get balanceGiven => real().withDefault(const Constant(0.0))();
  TextColumn get invoiceNumber => text().nullable()();
  DateTimeColumn get invoiceDate => dateTime().nullable()();
  TextColumn get billNo => text().nullable()();
  DateTimeColumn get billDates => dateTime().nullable()();
  IntColumn get status => intEnum<InvoiceStatus>()();
  IntColumn get paymentStatus => intEnum<PaymentStatus>()();
  RealColumn get paidAmount => real().withDefault(const Constant(0.0))();
  RealColumn get balanceAmount => real().withDefault(const Constant(0.0))();
  TextColumn get createdByUserId => text().nullable()();
  TextColumn get updatedByUserId => text().nullable()();
  TextColumn get saleType => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class SalesItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salesHeaderId => integer()();
  IntColumn get itemId => integer()();
  RealColumn get quantity => real()();
  RealColumn get rate => real()();
  RealColumn get discountPercent => real().withDefault(const Constant(0.0))();
  RealColumn get taxPercent => real().withDefault(const Constant(0.0))();
  RealColumn get tax => real()();
  RealColumn get amount => real()();
  RealColumn get costRate => real().withDefault(const Constant(0.0))();
  TextColumn get gstType => text().nullable()();
  IntColumn get variantId => integer().nullable()();
  RealColumn get multiplier => real().withDefault(const Constant(1.0))();
  TextColumn get variantName => text().nullable()();
}

class PaymentDetails extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salesHeaderId => integer()();
  TextColumn get paymentMethod => text()();
  RealColumn get amount => real()();
}

/// Outbox table: stores sale JSON payloads created offline, to be synced later.
class PendingSales extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jsonPayload => text()(); // Full request body as JSON string
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
}
