import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/tables/master_tables.dart';

/// DAO for Customers table.
class CustomerDao {
  final AppDatabase _db;
  CustomerDao(this._db);

  Future<List<Customer>> getAll() => _db.select(_db.customers).get();

  Stream<List<Customer>> watchAll() => _db.select(_db.customers).watch();

  Future<List<Customer>> getByStore(int storeId) =>
      (_db.select(_db.customers)..where((t) => t.storeId.equals(storeId)))
          .get();

  Future<Customer> getById(int id) =>
      (_db.select(_db.customers)..where((t) => t.id.equals(id))).getSingle();

  Future<int> insertCustomer(CustomersCompanion entry) =>
      _db.into(_db.customers).insert(entry);

  Future<void> insertAll(List<CustomersCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.customers, entries);
    });
  }

  Future<bool> updateCustomer(CustomersCompanion entry) =>
      (_db.update(_db.customers)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteCustomer(int id) =>
      (_db.delete(_db.customers)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.customers).go();
}

/// DAO for Vendors table.
class VendorDao {
  final AppDatabase _db;
  VendorDao(this._db);

  Future<List<Vendor>> getAll() => _db.select(_db.vendors).get();

  Stream<List<Vendor>> watchAll() => _db.select(_db.vendors).watch();

  Future<List<Vendor>> getByStore(int storeId) =>
      (_db.select(_db.vendors)..where((t) => t.storeId.equals(storeId))).get();

  Future<Vendor> getById(int id) =>
      (_db.select(_db.vendors)..where((t) => t.id.equals(id))).getSingle();

  Future<int> insertVendor(VendorsCompanion entry) =>
      _db.into(_db.vendors).insert(entry);

  Future<void> insertAll(List<VendorsCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.vendors, entries);
    });
  }

  Future<bool> updateVendor(VendorsCompanion entry) =>
      (_db.update(_db.vendors)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteVendor(int id) =>
      (_db.delete(_db.vendors)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.vendors).go();
}

/// DAO for Areas table.
class AreaDao {
  final AppDatabase _db;
  AreaDao(this._db);

  Future<List<Area>> getAll() => _db.select(_db.areas).get();

  Future<int> insertArea(AreasCompanion entry) =>
      _db.into(_db.areas).insert(entry);

  Future<void> insertAll(List<AreasCompanion> entries) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.areas, entries);
    });
  }

  Future<bool> updateArea(AreasCompanion entry) =>
      (_db.update(_db.areas)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteArea(int id) =>
      (_db.delete(_db.areas)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.areas).go();
}
