import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/master_tables.dart';

/// DAO for Items table.
class ItemDao {
  final AppDatabase _db;
  ItemDao(this._db);

  Future<List<Item>> getAll() => _db.select(_db.items).get();

  Stream<List<Item>> watchAll() => _db.select(_db.items).watch();

  Future<List<Item>> getByStore(int storeId) =>
      (_db.select(_db.items)..where((t) => t.storeId.equals(storeId))).get();

  Future<List<Item>> getByBranch(int branchId) =>
      (_db.select(_db.items)..where((t) => t.branchId.equals(branchId))).get();

  Future<List<Item>> getByCategory(int categoryId) =>
      (_db.select(_db.items)..where((t) => t.categoryId.equals(categoryId)))
          .get();

  Future<Item> getById(int id) =>
      (_db.select(_db.items)..where((t) => t.id.equals(id))).getSingle();

  Future<List<Item>> search(String query) => (_db.select(_db.items)
        ..where(
            (t) => t.itemName.like('%$query%') | t.barcode.like('%$query%')))
      .get();

  Future<int> insertItem(ItemsCompanion entry) =>
      _db.into(_db.items).insert(entry);

  Future<void> insertAll(List<ItemsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.items, entries);
    });
  }

  Future<bool> updateItem(ItemsCompanion entry) =>
      (_db.update(_db.items)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteItem(int id) =>
      (_db.delete(_db.items)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.items).go();
}

/// DAO for ItemVariants table.
class ItemVariantDao {
  final AppDatabase _db;
  ItemVariantDao(this._db);

  Future<List<ItemVariant>> getByItem(int itemId) =>
      (_db.select(_db.itemVariants)..where((t) => t.itemId.equals(itemId)))
          .get();

  Future<void> insertAll(List<ItemVariantsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.itemVariants, entries);
    });
  }

  Future<int> insertVariant(ItemVariantsCompanion entry) =>
      _db.into(_db.itemVariants).insert(entry);

  Future<bool> updateVariant(ItemVariantsCompanion entry) =>
      (_db.update(_db.itemVariants)
            ..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteVariant(int id) =>
      (_db.delete(_db.itemVariants)..where((t) => t.id.equals(id))).go();

  Future<void> deleteByItem(int itemId) =>
      (_db.delete(_db.itemVariants)..where((t) => t.itemId.equals(itemId)))
          .go();

  Future<void> deleteAll() => _db.delete(_db.itemVariants).go();

  /// Returns variants whose name matches [query] (case-insensitive, contains).
  Future<List<ItemVariant>> searchByName(String query) =>
      (_db.select(_db.itemVariants)
            ..where((t) => t.name.like('%$query%')))
          .get();
}
