import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';

/// DAO for QuotationHeaders table.
class QuotationHeaderDao {
  final AppDatabase _db;
  QuotationHeaderDao(this._db);

  Future<List<QuotationHeader>> getAll() =>
      (_db.select(_db.quotationHeaders)
            ..orderBy([(t) => OrderingTerm.desc(t.createdDate)]))
          .get();

  Future<QuotationHeader> getById(int id) =>
      (_db.select(_db.quotationHeaders)
            ..where((t) => t.quotationId.equals(id)))
          .getSingle();

  Future<int> insertHeader(QuotationHeadersCompanion entry) =>
      _db.into(_db.quotationHeaders).insert(entry);

  Future<void> insertAll(List<QuotationHeadersCompanion> entries) async {
    for (final e in entries) {
      await _db
          .into(_db.quotationHeaders)
          .insertOnConflictUpdate(e);
    }
  }

  Future<bool> updateHeader(QuotationHeadersCompanion entry) =>
      (_db.update(_db.quotationHeaders)
            ..where(
                (t) => t.quotationId.equals(entry.quotationId.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteHeader(int id) =>
      (_db.delete(_db.quotationHeaders)
            ..where((t) => t.quotationId.equals(id)))
          .go();

  Future<void> deleteAll() => _db.delete(_db.quotationHeaders).go();
}

/// DAO for QuotationItems table.
class QuotationItemDao {
  final AppDatabase _db;
  QuotationItemDao(this._db);

  Future<List<QuotationItem>> getByHeader(int quotationId) =>
      (_db.select(_db.quotationItems)
            ..where((t) => t.quotationId.equals(quotationId)))
          .get();

  Future<int> insertItem(QuotationItemsCompanion entry) =>
      _db.into(_db.quotationItems).insert(entry);

  Future<void> insertAll(List<QuotationItemsCompanion> entries) async {
    for (final e in entries) {
      await _db.into(_db.quotationItems).insertOnConflictUpdate(e);
    }
  }

  Future<int> deleteByHeader(int quotationId) =>
      (_db.delete(_db.quotationItems)
            ..where((t) => t.quotationId.equals(quotationId)))
          .go();

  Future<void> deleteAll() => _db.delete(_db.quotationItems).go();
}
