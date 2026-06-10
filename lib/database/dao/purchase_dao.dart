import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/purchase_tables.dart';

/// DAO for PurchaseHeaders and PurchaseItems tables.
class PurchaseDao {
  final AppDatabase _db;
  PurchaseDao(this._db);

  Future<List<PurchaseHeader>> getAllHeaders() =>
      _db.select(_db.purchaseHeaders).get();

  Future<List<PurchaseHeader>> getByBranch(int branchId) =>
      (_db.select(_db.purchaseHeaders)
            ..where((t) => t.branchId.equals(branchId)))
          .get();

  Future<PurchaseHeader> getById(int id) =>
      (_db.select(_db.purchaseHeaders) 
            ..where((t) => t.purchaseId.equals(id)))
          .getSingle();

  Future<int> insertHeader(PurchaseHeadersCompanion entry) =>
      _db.into(_db.purchaseHeaders).insert(entry);

  Future<void> insertAllHeaders(List<PurchaseHeadersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.purchaseHeaders, entries);
    });
  }

  Future<bool> updateHeader(PurchaseHeadersCompanion entry) =>
      (_db.update(_db.purchaseHeaders)
            ..where((t) => t.purchaseId.equals(entry.purchaseId.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<List<PurchaseItem>> getItemsByHeader(int purchaseId) =>
      (_db.select(_db.purchaseItems)
            ..where((t) => t.purchaseId.equals(purchaseId)))
          .get();

  Future<void> insertAllItems(List<PurchaseItemsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.purchaseItems, entries);
    });
  }

  Future<int> insertItem(PurchaseItemsCompanion entry) =>
      _db.into(_db.purchaseItems).insert(entry);

  Future<void> deleteAll() async {
    await _db.delete(_db.purchaseItems).go();
    await _db.delete(_db.purchaseHeaders).go();
  }
}
 