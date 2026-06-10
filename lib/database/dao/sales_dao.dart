import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/sales_tables.dart';

/// DAO for SalesHeaders and SalesItems tables.
class SalesDao {
  final AppDatabase _db;
  SalesDao(this._db);

  // ── Sales Headers ──

  Future<List<SalesHeader>> getAllHeaders() =>
      _db.select(_db.salesHeaders).get();

  Future<List<SalesHeader>> getHeadersByBranch(int branchId) =>
      (_db.select(_db.salesHeaders)
            ..where((t) => t.branchId.equals(branchId)))
          .get();

  Future<SalesHeader> getHeaderById(int id) =>
      (_db.select(_db.salesHeaders)..where((t) => t.id.equals(id)))
          .getSingle();

  Future<SalesHeader?> getHeaderByInvoiceNo(String invoiceNo) =>
      (_db.select(_db.salesHeaders)
            ..where((t) => t.invoiceNumber.equals(invoiceNo)))
          .getSingleOrNull();

  Future<int> insertHeader(SalesHeadersCompanion entry) =>
      _db.into(_db.salesHeaders).insert(entry);

  Future<void> insertAllHeaders(List<SalesHeadersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.salesHeaders, entries);
    });
  }

  Future<bool> updateHeader(SalesHeadersCompanion entry) =>
      (_db.update(_db.salesHeaders)
            ..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteHeader(int id) =>
      (_db.delete(_db.salesHeaders)..where((t) => t.id.equals(id))).go();

  // ── Sales Items ──

  Future<List<SalesItem>> getItemsByHeader(int salesHeaderId) =>
      (_db.select(_db.salesItems)
            ..where((t) => t.salesHeaderId.equals(salesHeaderId)))
          .get();

  Future<void> insertAllItems(List<SalesItemsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.salesItems, entries);
    });
  }

  Future<int> insertItem(SalesItemsCompanion entry) =>
      _db.into(_db.salesItems).insert(entry);

  Future<void> deleteItemsByHeader(int salesHeaderId) =>
      (_db.delete(_db.salesItems)
            ..where((t) => t.salesHeaderId.equals(salesHeaderId)))
          .go();

  // ── Payment Details ──

  Future<List<PaymentDetail>> getPaymentDetails(int salesHeaderId) =>
      (_db.select(_db.paymentDetails)
            ..where((t) => t.salesHeaderId.equals(salesHeaderId)))
          .get();

  Future<void> insertAllPaymentDetails(
          List<PaymentDetailsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.paymentDetails, entries);
    });
  }

  Future<void> deleteAll() async {
    await _db.delete(_db.salesItems).go();
    await _db.delete(_db.paymentDetails).go();
    await _db.delete(_db.salesHeaders).go();
  }
}
