import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';
import 'package:redneck_pos/features/auth/domain/entities/device_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/entities/outlet_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/staff_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/tenant_profile.dart';

DateTime _parseUtc(String raw) {
  return DateTime.tryParse(raw)?.toUtc() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

DateTime? _parseNullableUtc(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toUtc();
}

/// Anti-Corruption Layer (ACL) translating pure auth DTOs to domain entities.
extension TenantModelMapper on TenantModel {
  TenantProfile toEntity() {
    return TenantProfile(
      id: id,
      storeName: storeName,
      planTier: planTier.isEmpty ? 'lite' : planTier,
      authState: authState.isEmpty ? 'local_anonymous' : authState,
      createdAt: _parseUtc(createdAt),
      updatedAt: _parseUtc(updatedAt),
    );
  }
}

/// ACL mapper for [OutletModel].
extension OutletModelMapper on OutletModel {
  OutletProfile toEntity() {
    return OutletProfile(
      id: id,
      tenantId: tenantId,
      name: name.isEmpty ? 'Outlet Utama' : name,
      createdAt: _parseUtc(createdAt),
      updatedAt: _parseUtc(updatedAt),
    );
  }
}

/// ACL mapper for [DeviceModel].
extension DeviceModelMapper on DeviceModel {
  DeviceProfile toEntity() {
    return DeviceProfile(
      id: id,
      tenantId: tenantId,
      outletId: outletId,
      deviceCode: deviceCode.isEmpty ? 'K1' : deviceCode,
      createdAt: _parseUtc(createdAt),
      updatedAt: _parseUtc(updatedAt),
    );
  }
}

/// ACL mapper for [StaffProfileModel].
extension StaffProfileModelMapper on StaffProfileModel {
  StaffProfile toEntity() {
    return StaffProfile(
      id: id,
      tenantId: tenantId,
      outletId: outletId,
      name: name.isEmpty ? 'Owner' : name,
      role: role.isEmpty ? 'owner' : role,
      pinHash: pinHash,
      pinSalt: pinSalt,
      recoveryKeyHash: recoveryKeyHash,
      recoveryKeySalt: recoveryKeySalt,
      failedPinAttempts: failedPinAttempts < 0 ? 0 : failedPinAttempts,
      pinLockedUntil: _parseNullableUtc(pinLockedUntil),
      createdAt: _parseUtc(createdAt),
      updatedAt: _parseUtc(updatedAt),
    );
  }
}

/// ACL mapper for [LocalAccountBundleModel].
extension LocalAccountBundleMapper on LocalAccountBundleModel {
  LocalAccountSession toEntity() {
    return LocalAccountSession(
      tenant: tenant.toEntity(),
      outlet: outlet.toEntity(),
      device: device.toEntity(),
      owner: owner.toEntity(),
    );
  }
}
