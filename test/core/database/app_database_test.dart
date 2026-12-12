import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase', () {
    test('inserts tenant, outlet, device, and owner inside transaction with defaults', () async {
      const now = '2026-12-12T04:00:00.000Z';

      await db.transaction(() async {
        await db
            .into(db.tenants)
            .insert(
              TenantsCompanion.insert(
                id: 'tenant-uuid-1',
                storeName: 'Kedai Kopi Senja',
                createdAt: now,
                updatedAt: now,
              ),
            );
        await db
            .into(db.outlets)
            .insert(
              OutletsCompanion.insert(
                id: 'outlet-uuid-1',
                tenantId: 'tenant-uuid-1',
                createdAt: now,
                updatedAt: now,
              ),
            );
        await db
            .into(db.devices)
            .insert(
              DevicesCompanion.insert(
                id: 'device-uuid-1',
                tenantId: 'tenant-uuid-1',
                outletId: 'outlet-uuid-1',
                createdAt: now,
                updatedAt: now,
              ),
            );
        await db
            .into(db.staffProfiles)
            .insert(
              StaffProfilesCompanion.insert(
                id: 'staff-uuid-1',
                tenantId: 'tenant-uuid-1',
                outletId: 'outlet-uuid-1',
                pinHash: 'hashed-pin',
                pinSalt: 'salt-pin',
                recoveryKeyHash: 'hashed-key',
                recoveryKeySalt: 'salt-key',
                createdAt: now,
                updatedAt: now,
              ),
            );
      });

      final tenant = await db.select(db.tenants).getSingle();
      final outlet = await db.select(db.outlets).getSingle();
      final device = await db.select(db.devices).getSingle();
      final staff = await db.select(db.staffProfiles).getSingle();

      expect(tenant.storeName, 'Kedai Kopi Senja');
      expect(tenant.planTier, 'lite');
      expect(tenant.authState, 'local_anonymous');

      expect(outlet.name, 'Outlet Utama');
      expect(device.deviceCode, 'K1');

      expect(staff.name, 'Owner');
      expect(staff.role, 'owner');
      expect(staff.failedPinAttempts, 0);
      expect(staff.pinLockedUntil, isNull);
    });

    test('rolls back atomic transaction when an insert fails', () async {
      const now = '2026-12-12T04:00:00.000Z';

      await expectLater(
        () => db.transaction(() async {
          await db
              .into(db.tenants)
              .insert(
                TenantsCompanion.insert(
                  id: 'tenant-uuid-1',
                  storeName: 'Kedai Kopi Senja',
                  createdAt: now,
                  updatedAt: now,
                ),
              );
          throw StateError('simulated failure');
        }),
        throwsStateError,
      );

      final tenants = await db.select(db.tenants).get();
      expect(tenants, isEmpty);
    });
  });
}
