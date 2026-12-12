import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';

/// Combined DTO bundle representing the active local tenant, outlet, device,
/// and owner profile records.
class LocalAccountBundleModel {
  const LocalAccountBundleModel({
    required this.tenant,
    required this.outlet,
    required this.device,
    required this.owner,
  });

  final TenantModel tenant;
  final OutletModel outlet;
  final DeviceModel device;
  final StaffProfileModel owner;
}
