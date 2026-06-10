import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/master_tables.dart';

/// DAO for Categories table.
class CategoryDao {
  final AppDatabase _db;
  CategoryDao(this._db);

  Future<List<Category>> getAll() => _db.select(_db.categories).get();

  Stream<List<Category>> watchAll() => _db.select(_db.categories).watch();

  Future<List<Category>> getByStore(int storeId) =>
      (_db.select(_db.categories)..where((t) => t.storeId.equals(storeId)))
          .get();

  Future<Category> getById(int id) =>
      (_db.select(_db.categories)..where((t) => t.id.equals(id))).getSingle();

  Future<int> insertCategory(CategoriesCompanion entry) =>
      _db.into(_db.categories).insert(entry);

  Future<void> insertAll(List<CategoriesCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.categories, entries);
    });
  }

  Future<bool> updateCategory(CategoriesCompanion entry) =>
      (_db.update(_db.categories)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteCategory(int id) =>
      (_db.delete(_db.categories)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.categories).go();
}
