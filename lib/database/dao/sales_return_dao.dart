import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';

/// DAO for SalesReturnHeaders table.
class SalesReturnHeaderDao {
  final AppDatabase _db;
  SalesReturnHeaderDao(this._db);

  Future<List<SalesReturnHeader>> getAll() =>
      (_db.select(_db.salesReturnHeaders)
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<List<SalesReturnHeader>> getByBranch(int branchId) =>
      (_db.select(_db.salesReturnHeaders)
            ..where((t) => t.branchId.equals(branchId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<SalesReturnHeader> getById(int id) =>
      (_db.select(_db.salesReturnHeaders)..where((t) => t.id.equals(id)))
          .getSingle();

  Future<int> insertHeader(SalesReturnHeadersCompanion entry) =>
      _db.into(_db.salesReturnHeaders).insert(entry);

  Future<void> insertAll(List<SalesReturnHeadersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.salesReturnHeaders, entries);
    });
  }

  Future<int> deleteHeader(int id) =>
      (_db.delete(_db.salesReturnHeaders)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.salesReturnHeaders).go();
}

/// DAO for SalesReturnItems table.
class SalesReturnItemDao {
  final AppDatabase _db;
  SalesReturnItemDao(this._db);

  Future<List<SalesReturnItem>> getByHeader(int headerId) =>
      (_db.select(_db.salesReturnItems)
            ..where((t) => t.salesReturnHeaderId.equals(headerId)))
          .get();

  Future<int> insertItem(SalesReturnItemsCompanion entry) =>
      _db.into(_db.salesReturnItems).insert(entry);

  Future<void> insertAll(List<SalesReturnItemsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.salesReturnItems, entries);
    });
  }
 
  Future<void> deleteByHeader(int headerId) =>
      (_db.delete(_db.salesReturnItems)
            ..where((t) => t.salesReturnHeaderId.equals(headerId)))
          .go();

  Future<void> deleteAll() => _db.delete(_db.salesReturnItems).go();
}
