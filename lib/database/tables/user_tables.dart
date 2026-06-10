import 'package:drift/drift.dart';

class Modules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get moduleName => text()();
  DateTimeColumn get createdDate => dateTime()();
  DateTimeColumn get updatedDate => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get createdBy => text().nullable()();
  TextColumn get updatedBy => text().nullable()();
}

class UserModules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  IntColumn get storeId => integer()();
  IntColumn get moduleId => integer()();
  TextColumn get moduleName => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get assignedDate => dateTime()();
}

class Permissions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get permissionCode => text()();
  TextColumn get permissionName => text()();
  TextColumn get description => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
}

class UserPermissions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  IntColumn get permissionId => integer()();
  IntColumn get storeId => integer()();
  IntColumn get branchId => integer().nullable()();
  BoolColumn get isGranted => boolean().withDefault(const Constant(true))();
  DateTimeColumn get grantedAt => dateTime()();
  TextColumn get grantedBy => text().nullable()();
}

class UserActivityLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  TextColumn get action => text()();
  TextColumn get description => text().nullable()();
  TextColumn get entityType => text().nullable()();
  TextColumn get entityId => text().nullable()();
  TextColumn get ipAddress => text().nullable()();
  TextColumn get userAgent => text().nullable()();
  IntColumn get storeId => integer().nullable()();
  IntColumn get branchId => integer().nullable()();
  DateTimeColumn get timestamp => dateTime()();
}
