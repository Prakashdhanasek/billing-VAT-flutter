import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/kot_tables.dart';

/// DAO for KotHeaders and KotItems tables.
class KotDao {
  final AppDatabase _db;
  KotDao(this._db);

  // ── KOT Headers ──

  Future<List<KotHeader>> getAllHeaders() =>
      _db.select(_db.kotHeaders).get();

  Future<List<KotHeader>> getByBranch(int branchId) =>
      (_db.select(_db.kotHeaders)
            ..where((t) => t.branchId.equals(branchId)))
          .get();

  Future<KotHeader> getById(int id) =>
      (_db.select(_db.kotHeaders)..where((t) => t.id.equals(id))).getSingle();

  Future<KotHeader?> getByKotNo(String kotNo) =>
      (_db.select(_db.kotHeaders)..where((t) => t.kotNo.equals(kotNo)))
          .getSingleOrNull();

  Future<int> insertHeader(KotHeadersCompanion entry) =>
      _db.into(_db.kotHeaders).insert(entry);

  Future<void> insertAllHeaders(List<KotHeadersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.kotHeaders, entries);
    });
  }

  Future<bool> updateHeader(KotHeadersCompanion entry) =>
      (_db.update(_db.kotHeaders)
            ..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteHeader(int id) =>
      (_db.delete(_db.kotHeaders)..where((t) => t.id.equals(id))).go();

  // ── KOT Items ──

  Future<List<KotItem>> getItemsByHeader(int kotHeaderId) =>
      (_db.select(_db.kotItems)
            ..where((t) => t.kotHeaderId.equals(kotHeaderId)))
          .get();

  Future<void> insertAllItems(List<KotItemsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.kotItems, entries);
    });
  }

  Future<int> insertItem(KotItemsCompanion entry) =>
      _db.into(_db.kotItems).insert(entry);

  Future<bool> updateItem(KotItemsCompanion entry) =>
      (_db.update(_db.kotItems)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<void> deleteItemsByHeader(int kotHeaderId) =>
      (_db.delete(_db.kotItems)
            ..where((t) => t.kotHeaderId.equals(kotHeaderId)))
          .go();

  Future<void> deleteAll() async {
    await _db.delete(_db.kotItems).go();
    await _db.delete(_db.kotHeaders).go();
  }
}
