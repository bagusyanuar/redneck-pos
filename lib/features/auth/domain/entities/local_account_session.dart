import 'package:redneck_pos/features/auth/domain/entities/device_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/outlet_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/staff_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/tenant_profile.dart';

/// Complete active local store and owner session loaded from SQLite.
class LocalAccountSession {
  const LocalAccountSession({
    required this.tenant,
    required this.outlet,
    required this.device,
    required this.owner,
  });

  final TenantProfile tenant;
  final OutletProfile outlet;
  final DeviceProfile device;
  final StaffProfile owner;
}

/// Ephemeral onboarding draft passed from `CreatePinPage` to `RecoveryKeyPage`
/// so SQLite writes happen atomically only after Recovery Key acknowledgment.
class SetupDraft {
  const SetupDraft({
    required this.storeName,
    required this.outletName,
    required this.deviceCode,
    required this.pin,
    required this.recoveryKey,
  });

  final String storeName;
  final String outletName;
  final String deviceCode;
  final String pin;
  final String recoveryKey;
}
