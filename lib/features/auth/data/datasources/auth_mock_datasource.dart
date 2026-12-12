import 'dart:async';

import 'package:redneck_pos/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';

/// In-memory mock implementation of [AuthLocalDataSource] for rapid UI
/// prototyping when `MockFlags.auth` is enabled.
class AuthMockDataSourceImpl implements AuthLocalDataSource {
  AuthMockDataSourceImpl({LocalAccountBundleModel? initialAccount})
    : _activeAccount = initialAccount;

  final _controller = StreamController<LocalAccountBundleModel?>.broadcast();
  LocalAccountBundleModel? _activeAccount;

  @override
  Future<LocalAccountBundleModel?> getActiveAccount() async => _activeAccount;

  @override
  Stream<LocalAccountBundleModel?> watchActiveAccount() async* {
    yield _activeAccount;
    yield* _controller.stream;
  }

  @override
  Future<LocalAccountBundleModel> insertInitialSetup({
    required TenantModel tenant,
    required OutletModel outlet,
    required DeviceModel device,
    required StaffProfileModel owner,
  }) async {
    _activeAccount = LocalAccountBundleModel(
      tenant: tenant,
      outlet: outlet,
      device: device,
      owner: owner,
    );
    _controller.add(_activeAccount);
    return _activeAccount!;
  }

  @override
  Future<StaffProfileModel> updateOwnerPinSecurity({
    required String staffId,
    required int failedPinAttempts,
    required String? pinLockedUntil,
    required String updatedAt,
  }) async {
    final current = _activeAccount;
    if (current == null || current.owner.id != staffId) {
      throw StateError('Active owner account not found.');
    }

    final updatedOwner = StaffProfileModel(
      id: current.owner.id,
      tenantId: current.owner.tenantId,
      outletId: current.owner.outletId,
      name: current.owner.name,
      role: current.owner.role,
      pinHash: current.owner.pinHash,
      pinSalt: current.owner.pinSalt,
      recoveryKeyHash: current.owner.recoveryKeyHash,
      recoveryKeySalt: current.owner.recoveryKeySalt,
      failedPinAttempts: failedPinAttempts,
      pinLockedUntil: pinLockedUntil,
      createdAt: current.owner.createdAt,
      updatedAt: updatedAt,
    );

    _activeAccount = LocalAccountBundleModel(
      tenant: current.tenant,
      outlet: current.outlet,
      device: current.device,
      owner: updatedOwner,
    );
    _controller.add(_activeAccount);
    return updatedOwner;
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
    final current = _activeAccount;
    if (current == null || current.owner.id != staffId) {
      throw StateError('Active owner account not found.');
    }

    final updatedOwner = StaffProfileModel(
      id: current.owner.id,
      tenantId: current.owner.tenantId,
      outletId: current.owner.outletId,
      name: current.owner.name,
      role: current.owner.role,
      pinHash: pinHash,
      pinSalt: pinSalt,
      recoveryKeyHash: recoveryKeyHash,
      recoveryKeySalt: recoveryKeySalt,
      failedPinAttempts: 0,
      pinLockedUntil: null,
      createdAt: current.owner.createdAt,
      updatedAt: updatedAt,
    );

    _activeAccount = LocalAccountBundleModel(
      tenant: current.tenant,
      outlet: current.outlet,
      device: current.device,
      owner: updatedOwner,
    );
    _controller.add(_activeAccount);
    return _activeAccount!;
  }

  void dispose() {
    unawaited(_controller.close());
  }
}
