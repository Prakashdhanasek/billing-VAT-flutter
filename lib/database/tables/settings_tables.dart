import 'package:drift/drift.dart';

class GeneralSettingsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer()();
  BoolColumn get switchToRegionalLanguage => boolean().withDefault(const Constant(false))();
  BoolColumn get negativeStockEntry => boolean().withDefault(const Constant(false))();
  BoolColumn get showCashReceived => boolean().withDefault(const Constant(false))();
  BoolColumn get showCashBalance => boolean().withDefault(const Constant(false))();
  BoolColumn get receiptPreview => boolean().withDefault(const Constant(false))();
  BoolColumn get printPreviewScreen => boolean().withDefault(const Constant(false))();
  BoolColumn get showVariantType => boolean().withDefault(const Constant(false))();
  IntColumn get kotReceiptPrintCount => integer().withDefault(const Constant(1))();
  IntColumn get cashReceiptPrintCount => integer().withDefault(const Constant(1))();
  BoolColumn get sendKotToKitchen => boolean().withDefault(const Constant(true))();
  BoolColumn get sendCashReceipt => boolean().withDefault(const Constant(true))();
  BoolColumn get enableTakeawayUpdate => boolean().withDefault(const Constant(true))();
  IntColumn get tableOrderWaitTime => integer().withDefault(const Constant(30))();
  TextColumn get shopOpeningTime => text().nullable()(); // Stored as "HH:mm"
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'general_settings';
}

class InvoiceSettingsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get prefix => text().withDefault(const Constant('INV'))();
  IntColumn get lastNumber => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'invoice_settings';
}

class PaymentServicesTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  BoolColumn get cash => boolean().withDefault(const Constant(true))();
  BoolColumn get card => boolean().withDefault(const Constant(false))();
  BoolColumn get upi => boolean().withDefault(const Constant(false))();
  BoolColumn get credit => boolean().withDefault(const Constant(true))();
  BoolColumn get split => boolean().withDefault(const Constant(true))();
  TextColumn get bankAccountNumber => text().nullable()();
  TextColumn get upiId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'payment_services';
}

class ReceiptSettingsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  TextColumn get templateId => text().withDefault(const Constant('standard_80mm'))();
  TextColumn get paperSize => text().withDefault(const Constant('80mm'))();
  BoolColumn get showLogo => boolean().withDefault(const Constant(true))();
  BoolColumn get showQrCode => boolean().withDefault(const Constant(false))();
  BoolColumn get showBarcode => boolean().withDefault(const Constant(true))();
  BoolColumn get showMrp => boolean().withDefault(const Constant(true))();
  BoolColumn get showSavings => boolean().withDefault(const Constant(true))();
  BoolColumn get showTaxBreakdown => boolean().withDefault(const Constant(true))();
  BoolColumn get showAmountInWords => boolean().withDefault(const Constant(false))();
  BoolColumn get showCashReceived => boolean().withDefault(const Constant(false))();
  BoolColumn get showBalanceGiven => boolean().withDefault(const Constant(false))();
  BoolColumn get showItemHsn => boolean().withDefault(const Constant(false))();
  BoolColumn get showItemMrp => boolean().withDefault(const Constant(true))();
  BoolColumn get showItemRate => boolean().withDefault(const Constant(true))();
  BoolColumn get showStoreName => boolean().withDefault(const Constant(true))();
  BoolColumn get showStoreAddress => boolean().withDefault(const Constant(true))();
  BoolColumn get showStorePhone => boolean().withDefault(const Constant(true))();
  BoolColumn get showGstNumber => boolean().withDefault(const Constant(true))();
  BoolColumn get showCustomerName => boolean().withDefault(const Constant(true))();
  BoolColumn get showThankYouMessage => boolean().withDefault(const Constant(true))();
  TextColumn get thankYouMessage => text().withDefault(const Constant('Thank you for shopping!'))();
  BoolColumn get showReturnPolicy => boolean().withDefault(const Constant(false))();
  TextColumn get returnPolicyText => text().nullable()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get customHeaderText => text().nullable()();
  TextColumn get customFooterText => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  String get tableName => 'receipt_settings';
}

class Printers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  TextColumn get connectionType => text().withDefault(const Constant('bluetooth'))();
  TextColumn get paperSize => text().withDefault(const Constant('mm80'))();
  BoolColumn get autoCut => boolean().withDefault(const Constant(true))();
  IntColumn get printDensity => integer().withDefault(const Constant(5))();
  IntColumn get branchId => integer().nullable()();
  IntColumn get storeId => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isKot => boolean().withDefault(const Constant(false))();
  BoolColumn get isPrintAll => boolean().withDefault(const Constant(false))();
  BoolColumn get isCash => boolean().withDefault(const Constant(false))();
}

class PrinterCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get printerId => integer()();
  IntColumn get categoryId => integer()();
}

class UpiAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer()();
  TextColumn get upiId => text()();
  TextColumn get accountName => text().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

class PosTerminals extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer()();
  TextColumn get terminalName => text()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
