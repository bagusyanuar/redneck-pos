import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/features/auth/data/mappers/auth_mapper.dart';
import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';

void main() {
  group('Auth DTOs & ACL Mappers', () {
    test('models round-trip fromMap/toMap and fromJson/toJson', () {
      const now = '2026-12-12T04:00:00.000Z';

      final tenant = TenantModel.fromJson({
        'id': 't-1',
        'store_name': 'Warung Mba Sari',
        'plan_tier': 'lite',
        'auth_state': 'local_anonymous',
        'created_at': now,
        'updated_at': now,
      });
      expect(TenantModel.fromMap(tenant.toMap()).storeName, 'Warung Mba Sari');

      final outlet = OutletModel.fromJson({
        'id': 'o-1',
        'tenant_id': 't-1',
        'name': 'Outlet Utama',
        'created_at': now,
        'updated_at': now,
      });
      expect(OutletModel.fromMap(outlet.toMap()).name, 'Outlet Utama');

      final device = DeviceModel.fromJson({
        'id': 'd-1',
        'tenant_id': 't-1',
        'outlet_id': 'o-1',
        'device_code': 'K1',
        'created_at': now,
        'updated_at': now,
      });
      expect(DeviceModel.fromMap(device.toMap()).deviceCode, 'K1');

      final staff = StaffProfileModel.fromJson({
        'id': 's-1',
        'tenant_id': 't-1',
        'outlet_id': 'o-1',
        'name': 'Owner',
        'role': 'owner',
        'pin_hash': 'h1',
        'pin_salt': 's1',
        'recovery_key_hash': 'rh1',
        'recovery_key_salt': 'rs1',
        'failed_pin_attempts': 2,
        'pin_locked_until': null,
        'created_at': now,
        'updated_at': now,
      });
      expect(StaffProfileModel.fromMap(staff.toMap()).failedPinAttempts, 2);

      final session = LocalAccountBundleModel(
        tenant: tenant,
        outlet: outlet,
        device: device,
        owner: staff,
      ).toEntity();

      expect(session.tenant.storeName, 'Warung Mba Sari');
      expect(session.outlet.name, 'Outlet Utama');
      expect(session.device.deviceCode, 'K1');
      expect(session.owner.failedPinAttempts, 2);
      expect(session.owner.pinLockedUntil, isNull);
    });

    test('mapper applies safe defaults when optional/empty fields appear', () {
      const tenant = TenantModel(
        id: 't-1',
        storeName: 'Kedai',
        planTier: '',
        authState: '',
        createdAt: 'invalid-date',
        updatedAt: 'invalid-date',
      );
      const staff = StaffProfileModel(
        id: 's-1',
        tenantId: 't-1',
        outletId: 'o-1',
        name: '',
        role: '',
        pinHash: 'h',
        pinSalt: 's',
        recoveryKeyHash: 'rh',
        recoveryKeySalt: 'rs',
        failedPinAttempts: -3,
        pinLockedUntil: '',
        createdAt: '2026-12-12T04:00:00.000Z',
        updatedAt: '2026-12-12T04:00:00.000Z',
      );

      final tenantEntity = tenant.toEntity();
      final staffEntity = staff.toEntity();

      expect(tenantEntity.planTier, 'lite');
      expect(tenantEntity.authState, 'local_anonymous');
      expect(staffEntity.name, 'Owner');
      expect(staffEntity.role, 'owner');
      expect(staffEntity.failedPinAttempts, 0);
      expect(staffEntity.pinLockedUntil, isNull);
    });
  });
}
