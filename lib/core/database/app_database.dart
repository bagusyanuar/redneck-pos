import 'package:drift/drift.dart';
import 'package:drift_sqlite_async/drift_sqlite_async.dart';
import 'package:sqlite_async/sqlite_async.dart';

part 'app_database.g.dart';

/// Local tenant / store profile table using client-generated UUID primary keys
/// so Lite offline data migrates cleanly to Pro PostgreSQL + PowerSync.
@DataClassName('TenantRow')
class Tenants extends Table {
  TextColumn get id => text()();
  TextColumn get storeName => text()();
  TextColumn get planTier => text().withDefault(const Constant('lite'))();
  TextColumn get authState =>
      text().withDefault(const Constant('local_anonymous'))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Outlet profile table linked to [Tenants].
@TableIndex(name: 'idx_outlets_tenant_id', columns: {#tenantId})
@DataClassName('OutletRow')
class Outlets extends Table {
  TextColumn get id => text()();
  TextColumn get tenantId => text()();
  TextColumn get name => text().withDefault(const Constant('Outlet Utama'))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// POS terminal / device profile storing [deviceCode] for offline receipt
/// numbering (`<DEVICE_CODE>-YYMMDD-XXXX`).
@TableIndex(name: 'idx_devices_tenant_outlet', columns: {#tenantId, #outletId})
@DataClassName('DeviceRow')
class Devices extends Table {
  TextColumn get id => text()();
  TextColumn get tenantId => text()();
  TextColumn get outletId => text()();
  TextColumn get deviceCode => text().withDefault(const Constant('K1'))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local staff / owner profile storing salted cryptographic hashes for PIN and
/// offline Recovery Key (never plain-text secrets).
@TableIndex(name: 'idx_staff_profiles_tenant_role', columns: {#tenantId, #role})
@DataClassName('StaffProfileRow')
class StaffProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get tenantId => text()();
  TextColumn get outletId => text()();
  TextColumn get name => text().withDefault(const Constant('Owner'))();
  TextColumn get role => text().withDefault(const Constant('owner'))();
  TextColumn get pinHash => text()();
  TextColumn get pinSalt => text()();
  TextColumn get recoveryKeyHash => text()();
  TextColumn get recoveryKeySalt => text()();
  IntColumn get failedPinAttempts => integer().withDefault(const Constant(0))();
  TextColumn get pinLockedUntil => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Primary Drift database backed by `sqlite_async` (`SqliteAsyncDriftConnection`)
/// so Lite runs purely offline in WAL mode and Pro can share the underlying
/// `sqlite_async` connection with PowerSync.
@DriftDatabase(tables: [Tenants, Outlets, Devices, StaffProfiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase(SqliteConnection connection)
    : super(SqliteAsyncDriftConnection(connection));

  /// Alternative constructor for unit/widget tests (e.g. `NativeDatabase.memory()`).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;
}
