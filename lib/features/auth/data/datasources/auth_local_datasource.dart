import 'package:drift/drift.dart';

import 'package:redneck_pos/core/database/app_database.dart';
import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';

/// Local persistence contract for Lite tenant, outlet, device, and owner
/// profile records.
abstract interface class AuthLocalDataSource {
  Future<LocalAccountBundleModel?> getActiveAccount();

  Stream<LocalAccountBundleModel?> watchActiveAccount();

  Future<LocalAccountBundleModel> insertInitialSetup({
    required TenantModel tenant,
    required OutletModel outlet,
    required DeviceModel device,
    required StaffProfileModel owner,
  });

  Future<StaffProfileModel> updateOwnerPinSecurity({
    required String staffId,
    required int failedPinAttempts,
    required String? pinLockedUntil,
    required String updatedAt,
  });

  Future<LocalAccountBundleModel> updateOwnerCredentials({
    required String staffId,
    required String pinHash,
    required String pinSalt,
    required String recoveryKeyHash,
    required String recoveryKeySalt,
    required String updatedAt,
  });
}

/// Drift + `sqlite_async` implementation of [AuthLocalDataSource].
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  const AuthLocalDataSourceImpl(this._getDatabase);

  AuthLocalDataSourceImpl.withDatabase(AppDatabase db)
    : _getDatabase = (() async => db);

  final Future<AppDatabase> Function() _getDatabase;

  @override
  Future<LocalAccountBundleModel?> getActiveAccount() async {
    final db = await _getDatabase();
    final ownerRow =
        await (db.select(db.staffProfiles)
              ..where((t) => t.role.equals('owner'))
              ..limit(1))
            .getSingleOrNull();
    if (ownerRow == null) return null;

    return _loadBundleForOwner(db, ownerRow);
  }

  @override
  Stream<LocalAccountBundleModel?> watchActiveAccount() {
    return Stream.fromFuture(_getDatabase()).asyncExpand((db) {
      final query = db.select(db.staffProfiles)
        ..where((t) => t.role.equals('owner'))
        ..limit(1);

      return query.watchSingleOrNull().asyncMap((ownerRow) async {
        if (ownerRow == null) return null;
        return _loadBundleForOwner(db, ownerRow);
      });
    });
  }

  @override
  Future<LocalAccountBundleModel> insertInitialSetup({
    required TenantModel tenant,
    required OutletModel outlet,
    required DeviceModel device,
    required StaffProfileModel owner,
  }) async {
    final db = await _getDatabase();
    await db.transaction(() async {
      await db
          .into(db.tenants)
          .insert(
            TenantsCompanion.insert(
              id: tenant.id,
              storeName: tenant.storeName,
              planTier: Value(tenant.planTier),
              authState: Value(tenant.authState),
              createdAt: tenant.createdAt,
              updatedAt: tenant.updatedAt,
            ),
          );

      await db
          .into(db.outlets)
          .insert(
            OutletsCompanion.insert(
              id: outlet.id,
              tenantId: outlet.tenantId,
              name: Value(outlet.name),
              createdAt: outlet.createdAt,
              updatedAt: outlet.updatedAt,
            ),
          );

      await db
          .into(db.devices)
          .insert(
            DevicesCompanion.insert(
              id: device.id,
              tenantId: device.tenantId,
              outletId: device.outletId,
              deviceCode: Value(device.deviceCode),
              createdAt: device.createdAt,
              updatedAt: device.updatedAt,
            ),
          );

      await db
          .into(db.staffProfiles)
          .insert(
            StaffProfilesCompanion.insert(
              id: owner.id,
              tenantId: owner.tenantId,
              outletId: owner.outletId,
              name: Value(owner.name),
              role: Value(owner.role),
              pinHash: owner.pinHash,
              pinSalt: owner.pinSalt,
              recoveryKeyHash: owner.recoveryKeyHash,
              recoveryKeySalt: owner.recoveryKeySalt,
              failedPinAttempts: Value(owner.failedPinAttempts),
              pinLockedUntil: Value(owner.pinLockedUntil),
              createdAt: owner.createdAt,
              updatedAt: owner.updatedAt,
            ),
          );
    });

    return LocalAccountBundleModel(
      tenant: tenant,
      outlet: outlet,
      device: device,
      owner: owner,
    );
  }

  @override
  Future<StaffProfileModel> updateOwnerPinSecurity({
    required String staffId,
    required int failedPinAttempts,
    required String? pinLockedUntil,
    required String updatedAt,
  }) async {
    final db = await _getDatabase();
    await (db.update(
      db.staffProfiles,
    )..where((t) => t.id.equals(staffId))).write(
      StaffProfilesCompanion(
        failedPinAttempts: Value(failedPinAttempts),
        pinLockedUntil: Value(pinLockedUntil),
        updatedAt: Value(updatedAt),
      ),
    );

    final updated = await (db.select(
      db.staffProfiles,
    )..where((t) => t.id.equals(staffId))).getSingle();
    return _staffFromRow(updated);
  }

  @override
  Future<LocalAccountBundleModel> updateOwnerCredentials({
    required String staffId,
    required String pinHash,
    required String pinSalt,
    required String recoveryKeyHash,
    required String recoveryKeySalt,
    required String updatedAt,
  }) async {
    final db = await _getDatabase();
    await db.transaction(() async {
      await (db.update(
        db.staffProfiles,
      )..where((t) => t.id.equals(staffId))).write(
        StaffProfilesCompanion(
          pinHash: Value(pinHash),
          pinSalt: Value(pinSalt),
          recoveryKeyHash: Value(recoveryKeyHash),
          recoveryKeySalt: Value(recoveryKeySalt),
          failedPinAttempts: const Value(0),
          pinLockedUntil: const Value(null),
          updatedAt: Value(updatedAt),
        ),
      );
    });

    final ownerRow = await (db.select(
      db.staffProfiles,
    )..where((t) => t.id.equals(staffId))).getSingle();
    final bundle = await _loadBundleForOwner(db, ownerRow);
    if (bundle == null) {
      throw StateError('Owner account missing after credential update.');
    }
    return bundle;
  }

  Future<LocalAccountBundleModel?> _loadBundleForOwner(
    AppDatabase db,
    StaffProfileRow ownerRow,
  ) async {
    final tenantRow =
        await (db.select(db.tenants)
              ..where((t) => t.id.equals(ownerRow.tenantId))
              ..limit(1))
            .getSingleOrNull();
    if (tenantRow == null) return null;

    final outletRow =
        await (db.select(db.outlets)
              ..where((t) => t.id.equals(ownerRow.outletId))
              ..limit(1))
            .getSingleOrNull();
    if (outletRow == null) return null;

    final deviceRow =
        await (db.select(db.devices)
              ..where((t) => t.outletId.equals(outletRow.id))
              ..limit(1))
            .getSingleOrNull();
    if (deviceRow == null) return null;

    return LocalAccountBundleModel(
      tenant: TenantModel(
        id: tenantRow.id,
        storeName: tenantRow.storeName,
        planTier: tenantRow.planTier,
        authState: tenantRow.authState,
        createdAt: tenantRow.createdAt,
        updatedAt: tenantRow.updatedAt,
      ),
      outlet: OutletModel(
        id: outletRow.id,
        tenantId: outletRow.tenantId,
        name: outletRow.name,
        createdAt: outletRow.createdAt,
        updatedAt: outletRow.updatedAt,
      ),
      device: DeviceModel(
        id: deviceRow.id,
        tenantId: deviceRow.tenantId,
        outletId: deviceRow.outletId,
        deviceCode: deviceRow.deviceCode,
        createdAt: deviceRow.createdAt,
        updatedAt: deviceRow.updatedAt,
      ),
      owner: _staffFromRow(ownerRow),
    );
  }

  StaffProfileModel _staffFromRow(StaffProfileRow row) {
    return StaffProfileModel(
      id: row.id,
      tenantId: row.tenantId,
      outletId: row.outletId,
      name: row.name,
      role: row.role,
      pinHash: row.pinHash,
      pinSalt: row.pinSalt,
      recoveryKeyHash: row.recoveryKeyHash,
      recoveryKeySalt: row.recoveryKeySalt,
      failedPinAttempts: row.failedPinAttempts,
      pinLockedUntil: row.pinLockedUntil,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
