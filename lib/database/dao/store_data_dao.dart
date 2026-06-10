import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/store_tables.dart';
import 'package:accounting_flutter/database/tables/settings_tables.dart';
import 'package:accounting_flutter/database/tables/master_tables.dart';
import 'package:accounting_flutter/database/tables/accounting_tables.dart';

/// DAO for Store-level data: Store, Branch, OrderTypes, Ledgers, AccountGroups, Settings.
class StoreDataDao {
  final AppDatabase _db;
  StoreDataDao(this._db);

  // ── Store ──
  Future<void> insertStore(StoresCompanion entry) =>
      _db.into(_db.stores).insertOnConflictUpdate(entry).then((_) {});

  Future<Store?> getStore(int id) =>
      (_db.select(_db.stores)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<Store?> getFirstStore() =>
      (_db.select(_db.stores)..limit(1)).getSingleOrNull();

  Future<bool> updateStore(StoresCompanion entry) =>
      (_db.update(_db.stores)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  // ── Branch ──
  Future<void> insertBranch(BranchesCompanion entry) =>
      _db.into(_db.branches).insertOnConflictUpdate(entry).then((_) {});

  Future<void> insertAllBranches(List<BranchesCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.branches, entries);
    });
  }

  Future<Branche?> getBranch(int id) =>
      (_db.select(_db.branches)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<List<Branche>> getAllBranches() =>
      _db.select(_db.branches).get();

  Future<bool> updateBranch(BranchesCompanion entry) =>
      (_db.update(_db.branches)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  // ── Order Types ──
  Future<void> insertAllOrderTypes(List<OrderTypesCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.orderTypes, entries);
    });
  }

  Future<List<OrderType>> getOrderTypes() =>
      _db.select(_db.orderTypes).get();

  // ── Manufacturers ──
  Future<void> insertAllManufacturers(
      List<ManufacturersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.manufacturers, entries);
    });
  }

  Future<List<Manufacturer>> getManufacturers() =>
      _db.select(_db.manufacturers).get();

  // ── Salesmen ──
  Future<void> insertAllSalesmen(List<SalesmenCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.salesmen, entries);
    });
  }

  Future<List<SalesmenData>> getSalesmen() => _db.select(_db.salesmen).get();

  // ── Account Groups ──
  Future<void> insertAllAccountGroups(
      List<AccountGroupsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.accountGroups, entries);
    });
  }

  // ── Ledgers ──
  Future<void> insertAllLedgers(List<LedgersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.ledgers, entries);
    });
  }

  Future<List<Ledger>> getLedgers() => _db.select(_db.ledgers).get();

  // ── General Settings ──
  Future<void> insertGeneralSettings(GeneralSettingsTableCompanion entry) =>
      _db.into(_db.generalSettingsTable).insert(entry).then((_) {});

  Future<GeneralSettingsTableData?> getGeneralSettings(int branchId) async {
    final rows = await (_db.select(_db.generalSettingsTable)
          ..where((t) => t.branchId.equals(branchId)))
        .get();
    if (rows.isEmpty) return null;
    if (rows.length > 1) {
      // Clean up duplicates — keep only the latest row
      final latest = rows.last;
      for (final row in rows) {
        if (row.id != latest.id) {
          await (_db.delete(_db.generalSettingsTable)
            ..where((t) => t.id.equals(row.id)))
            .go();
        }
      }
      return latest;
    }
    return rows.first;
  }

  // ── Invoice Settings ──
  Future<void> insertInvoiceSettings(InvoiceSettingsTableCompanion entry) =>
      _db.into(_db.invoiceSettingsTable).insert(entry).then((_) {});

  // ── Payment Services ──
  Future<void> insertPaymentServices(PaymentServicesTableCompanion entry) =>
      _db.into(_db.paymentServicesTable).insert(entry).then((_) {});

  Future<void> upsertPaymentServices(PaymentServicesTableCompanion entry) =>
      _db.into(_db.paymentServicesTable).insertOnConflictUpdate(entry).then((_) {});

  Future<PaymentServicesTableData?> getPaymentServices(int branchId) =>
      (_db.select(_db.paymentServicesTable)
            ..where((t) => t.branchId.equals(branchId)))
          .getSingleOrNull();

  Future<PaymentServicesTableData?> getFirstPaymentServices() =>
      (_db.select(_db.paymentServicesTable)..limit(1)).getSingleOrNull();

  // ── Receipt Settings ──
  Future<void> insertReceiptSettings(ReceiptSettingsTableCompanion entry) =>
      _db.into(_db.receiptSettingsTable).insert(entry).then((_) {});

  Future<ReceiptSettingsTableData?> getReceiptSettings() =>
      (_db.select(_db.receiptSettingsTable)..limit(1)).getSingleOrNull();

  Future<void> upsertReceiptSettings(ReceiptSettingsTableCompanion entry) async {
    final existing = await getReceiptSettings();
    if (existing != null) {
      await (_db.update(_db.receiptSettingsTable)
            ..where((t) => t.id.equals(existing.id)))
          .write(entry);
    } else {
      // Ensure createdAt is present for new inserts
      final now = DateTime.now();
      final withTimestamps = entry.copyWith(
        createdAt: entry.createdAt.present ? entry.createdAt : Value(now),
        updatedAt: entry.updatedAt.present ? entry.updatedAt : Value(now),
      );
      await _db.into(_db.receiptSettingsTable).insert(withTimestamps);
    }
  }

  // ── UPI Accounts ──
  Future<List<UpiAccount>> getUpiAccounts(int branchId) =>
      (_db.select(_db.upiAccounts)..where((t) => t.branchId.equals(branchId))).get();

  Future<int> insertUpiAccount(UpiAccountsCompanion entry) =>
      _db.into(_db.upiAccounts).insert(entry);

  Future<void> setUpiAccountDefault(int branchId, int upiAccountId) async {
    await (_db.update(_db.upiAccounts)..where((t) => t.branchId.equals(branchId)))
        .write(const UpiAccountsCompanion(isDefault: Value(false)));
    await (_db.update(_db.upiAccounts)..where((t) => t.id.equals(upiAccountId)))
        .write(const UpiAccountsCompanion(isDefault: Value(true)));
  }

  Future<void> deleteUpiAccount(int upiAccountId) =>
      (_db.delete(_db.upiAccounts)..where((t) => t.id.equals(upiAccountId))).go();

  // ── POS Terminals ──
  Future<List<PosTerminal>> getPosTerminals(int branchId) =>
      (_db.select(_db.posTerminals)..where((t) => t.branchId.equals(branchId))).get();

  Future<int> insertPosTerminal(PosTerminalsCompanion entry) =>
      _db.into(_db.posTerminals).insert(entry);

  Future<void> setPosTerminalDefault(int branchId, int posTerminalId) async {
    await (_db.update(_db.posTerminals)..where((t) => t.branchId.equals(branchId)))
        .write(const PosTerminalsCompanion(isDefault: Value(false)));
    await (_db.update(_db.posTerminals)..where((t) => t.id.equals(posTerminalId)))
        .write(const PosTerminalsCompanion(isDefault: Value(true)));
  }

  Future<void> deletePosTerminal(int posTerminalId) =>
      (_db.delete(_db.posTerminals)..where((t) => t.id.equals(posTerminalId))).go();

  /// Clear all store-level cached data.
  Future<void> deleteAll() async {
    await _db.delete(_db.orderTypes).go();
    await _db.delete(_db.manufacturers).go();
    await _db.delete(_db.salesmen).go();
    await _db.delete(_db.accountGroups).go();
    await _db.delete(_db.ledgers).go();
    await _db.delete(_db.generalSettingsTable).go();
    await _db.delete(_db.invoiceSettingsTable).go();
    await _db.delete(_db.paymentServicesTable).go();
    await _db.delete(_db.receiptSettingsTable).go();
    await _db.delete(_db.branches).go();
    await _db.delete(_db.stores).go();
  }
}
