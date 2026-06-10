import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/database/tables/store_tables.dart';
import 'package:accounting_flutter/database/tables/master_tables.dart';
import 'package:accounting_flutter/database/tables/sales_tables.dart';
import 'package:accounting_flutter/database/tables/purchase_tables.dart';
import 'package:accounting_flutter/database/tables/purchase_order_tables.dart';
import 'package:accounting_flutter/database/tables/kot_tables.dart';
import 'package:accounting_flutter/database/tables/held_cart_tables.dart';
import 'package:accounting_flutter/database/tables/quotation_tables.dart';
import 'package:accounting_flutter/database/tables/return_tables.dart';
import 'package:accounting_flutter/database/tables/delivery_tables.dart';
import 'package:accounting_flutter/database/tables/cake_order_tables.dart';
import 'package:accounting_flutter/database/tables/accounting_tables.dart';
import 'package:accounting_flutter/database/tables/voucher_tables.dart';
import 'package:accounting_flutter/database/tables/inventory_tables.dart';
import 'package:accounting_flutter/database/tables/settings_tables.dart';
import 'package:accounting_flutter/database/tables/user_tables.dart';
import 'package:accounting_flutter/database/tables/day_end_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  // Store & Branch
  Stores, Branches, BranchTables, StoreUsers,
  // Masters
  Categories, Items, ItemVariants, ItemOrderTypePrices, PendingItems,
  Customers, Vendors, Manufacturers, Salesmen, OrderTypes, Areas,
  // Sales
  SalesHeaders, SalesItems, PaymentDetails, PendingSales,
  // Purchases
  PurchaseHeaders, PurchaseItems, PendingPurchases,
  PurchaseOrderHeaders, PurchaseOrderItems,
  // KOT
  KotHeaders, KotItems,
  // Held Carts
  HeldCarts, HeldCartItems,
  // Quotations
  QuotationHeaders, QuotationItems, PendingQuotations,
  // Returns
  SalesReturns, SalesReturnHeaders, SalesReturnItems, PendingSalesReturns,
  PurchaseReturns, PurchaseReturnItems,
  // Delivery & Receipt Notes
  DeliveryNotes, DeliveryNoteItems, ReceiptNotes, ReceiptNoteItems,
  // Cake Orders
  CakeOrders, CakeOrderItems,
  // Accounting
  AccountGroups, Ledgers, JournalEntries, JournalEntryDetails, InvoicePayments,
  // Vouchers
  PaymentVouchers, PaymentVoucherEntries, ReceiptVouchers, ReceiptVoucherEntries,
  // Inventory
  InventoryBatches, OpeningStocks, StockAdjustments,
  // Settings
  GeneralSettingsTable, InvoiceSettingsTable, PaymentServicesTable,
  ReceiptSettingsTable, Printers, PrinterCategories, UpiAccounts, PosTerminals,
  // Users & Permissions
  Modules, UserModules, Permissions, UserPermissions, UserActivityLogs,
  // Day End
  DayEndClosings, ImportHistories,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase._internal() : super(_openConnection());

  static AppDatabase? _instance;

  /// Singleton access to the database.
  static AppDatabase get instance {
    _instance ??= AppDatabase._internal();
    return _instance!;
  }

  /// Reset the singleton after a restore to reopen the database
  static void resetInstance() {
    _instance = null;
  }

  /// Clear all data from every table (used on logout to prevent cross-account conflicts).
  Future<void> clearAllData() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
  }

  /// Bump this number whenever you change the schema (add/modify tables).
  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.createTable(pendingItems);
        }
        if (from < 3) {
          // Add invoicePrefix and invoiceLastNumber to branches table
          await customStatement('ALTER TABLE branches ADD COLUMN invoice_prefix TEXT');
          await customStatement('ALTER TABLE branches ADD COLUMN invoice_last_number INTEGER NOT NULL DEFAULT 0');
        }
        if (from < 4) {
          // Add billNo and customerName columns to sales_return_headers
          await customStatement('ALTER TABLE sales_return_headers ADD COLUMN bill_no TEXT');
          await customStatement('ALTER TABLE sales_return_headers ADD COLUMN customer_name TEXT');
          // Create pending_sales_returns outbox table
          await m.createTable(pendingSalesReturns);
        }
        if (from < 5) {
          // Create pending_quotations outbox table
          await m.createTable(pendingQuotations);
        }
        if (from < 6) {
          // Add gstInSalesRate and gstInPurchaseRate to items and item_variants
          await customStatement('ALTER TABLE items ADD COLUMN gst_in_sales_rate REAL');
          await customStatement('ALTER TABLE items ADD COLUMN gst_in_purchase_rate REAL');
          await customStatement('ALTER TABLE item_variants ADD COLUMN gst_in_sales_rate REAL');
          await customStatement('ALTER TABLE item_variants ADD COLUMN gst_in_purchase_rate REAL');
        }
        if (from < 7) {
          // Create pending_purchases outbox table
          await m.createTable(pendingPurchases);
        }
        if (from < 8) {
          // Create areas table for offline Retail module
          await m.createTable(areas);
        }
        if (from < 9) {
          // Add areaId column to customers for offline area-wise reports
          await customStatement('ALTER TABLE customers ADD COLUMN area_id INTEGER');
        }
        if (from < 10) {
          // Add localSalesInvoicePrefix and localSalesInvoiceLastNumber to branches
          await customStatement('ALTER TABLE branches ADD COLUMN local_sales_invoice_prefix TEXT');
          await customStatement('ALTER TABLE branches ADD COLUMN local_sales_invoice_last_number INTEGER NOT NULL DEFAULT 0');
        }
        if (from < 11) {
          // Add saleType to sales_headers for offline sale type filtering
          await customStatement('ALTER TABLE sales_headers ADD COLUMN sale_type TEXT');
        }
        if (from < 12) {
          // Add serialNumberAvailable to items and item_variants
          await customStatement('ALTER TABLE items ADD COLUMN serial_number_available INTEGER NOT NULL DEFAULT 0');
          await customStatement('ALTER TABLE item_variants ADD COLUMN serial_number_available INTEGER NOT NULL DEFAULT 0');
        }
      },
      beforeOpen: (details) async {
        // Safety net: create pending_items if it doesn't exist yet
        await customStatement(
          'CREATE TABLE IF NOT EXISTS "pending_items" ('
          '"id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
          '"local_item_id" INTEGER NOT NULL, '
          '"json_payload" TEXT NOT NULL, '
          '"image_path" TEXT, '
          '"created_at" INTEGER NOT NULL, '
          '"is_synced" INTEGER NOT NULL DEFAULT 0, '
          '"error_message" TEXT'
          ')',
        );
      },
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'interface360.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
