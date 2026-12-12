import 'package:uuid/uuid.dart';

import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:redneck_pos/features/auth/data/mappers/auth_mapper.dart';
import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

/// Concrete [AuthRepository] backed by local SQLite (via [AuthLocalDataSource])
/// and PBKDF2-HMAC-SHA256 verification.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._localDataSource,
    required PinCryptoService cryptoService,
    Uuid? uuid,
    DateTime Function()? nowUtc,
  }) : _crypto = cryptoService,
       _uuid = uuid ?? const Uuid(),
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final AuthLocalDataSource _localDataSource;
  final PinCryptoService _crypto;
  final Uuid _uuid;
  final DateTime Function() _nowUtc;

  @override
  Future<Result<LocalAccountSession?>> getActiveAccount() async {
    try {
      final bundle = await _localDataSource.getActiveAccount();
      return Success(bundle?.toEntity());
    } catch (e) {
      return Err(
        DatabaseFailure(
          'Gagal membaca akun lokal dari database: $e',
          code: 'db_read_failed',
        ),
      );
    }
  }

  @override
  Stream<LocalAccountSession?> watchActiveAccount() {
    return _localDataSource.watchActiveAccount().map(
      (bundle) => bundle?.toEntity(),
    );
  }

  @override
  Future<Result<LocalAccountSession>> commitInitialLocalSetup({
    required String storeName,
    required String outletName,
    required String deviceCode,
    required String pin,
    required String recoveryKey,
  }) async {
    try {
      final nowIso = _nowUtc().toIso8601String();
      final tenantId = _uuid.v4();
      final outletId = _uuid.v4();
      final deviceId = _uuid.v4();
      final ownerId = _uuid.v4();

      final pinSalt = _crypto.generateSalt();
      final pinHash = await _crypto.hashSecret(pin, pinSalt);

      final normalizedKey = _crypto.normalizeRecoveryKey(recoveryKey);
      final recoverySalt = _crypto.generateSalt();
      final recoveryHash = await _crypto.hashSecret(
        normalizedKey,
        recoverySalt,
      );

      final bundle = await _localDataSource.insertInitialSetup(
        tenant: TenantModel(
          id: tenantId,
          storeName: storeName,
          planTier: 'lite',
          authState: 'local_anonymous',
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
        outlet: OutletModel(
          id: outletId,
          tenantId: tenantId,
          name: outletName,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
        device: DeviceModel(
          id: deviceId,
          tenantId: tenantId,
          outletId: outletId,
          deviceCode: deviceCode,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
        owner: StaffProfileModel(
          id: ownerId,
          tenantId: tenantId,
          outletId: outletId,
          name: 'Owner',
          role: 'owner',
          pinHash: pinHash,
          pinSalt: pinSalt,
          recoveryKeyHash: recoveryHash,
          recoveryKeySalt: recoverySalt,
          failedPinAttempts: 0,
          pinLockedUntil: null,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
      );

      return Success(bundle.toEntity());
    } catch (e) {
      return Err(
        DatabaseFailure(
          'Gagal menyimpan data toko dan PIN ke perangkat: $e',
          code: 'db_setup_failed',
        ),
      );
    }
  }

  @override
  Future<Result<LocalAccountSession>> verifyOwnerPin({
    required String pin,
  }) async {
    try {
      final bundle = await _localDataSource.getActiveAccount();
      if (bundle == null) {
        return const Err(
          NotFoundFailure(
            'Profil toko lokal belum ditemukan.',
            code: 'account_not_found',
          ),
        );
      }

      final now = _nowUtc();
      final lockedUntilRaw = bundle.owner.pinLockedUntil;
      if (lockedUntilRaw != null && lockedUntilRaw.isNotEmpty) {
        final lockedUntil = DateTime.tryParse(lockedUntilRaw)?.toUtc();
        if (lockedUntil != null && lockedUntil.isAfter(now)) {
          final remaining = _clampCooldownSeconds(lockedUntil.difference(now));
          return Err(
            AuthFailure(
              'Terlalu banyak percobaan PIN salah. Tunggu $remaining detik.',
              code: 'pin_locked',
              remainingCooldownSeconds: remaining,
            ),
          );
        }
      }

      final isValid = await _crypto.verifySecret(
        secret: pin,
        salt: bundle.owner.pinSalt,
        storedHash: bundle.owner.pinHash,
      );

      if (isValid) {
        if (bundle.owner.failedPinAttempts > 0 ||
            bundle.owner.pinLockedUntil != null) {
          final clearedOwner = await _localDataSource.updateOwnerPinSecurity(
            staffId: bundle.owner.id,
            failedPinAttempts: 0,
            pinLockedUntil: null,
            updatedAt: now.toIso8601String(),
          );
          return Success(
            LocalAccountBundleModel(
              tenant: bundle.tenant,
              outlet: bundle.outlet,
              device: bundle.device,
              owner: clearedOwner,
            ).toEntity(),
          );
        }
        return Success(bundle.toEntity());
      }

      // If previous cooldown already expired, restart failure counter from 1.
      final previousAttempts = _isCooldownExpired(lockedUntilRaw, now)
          ? 0
          : bundle.owner.failedPinAttempts;
      final nextAttempts = previousAttempts + 1;

      if (nextAttempts >= PinCryptoService.maxFailedAttempts) {
        final lockSeconds = PinCryptoService.cooldownDuration.inSeconds;
        final lockUntil = now
            .add(PinCryptoService.cooldownDuration)
            .toIso8601String();
        await _localDataSource.updateOwnerPinSecurity(
          staffId: bundle.owner.id,
          failedPinAttempts: nextAttempts,
          pinLockedUntil: lockUntil,
          updatedAt: now.toIso8601String(),
        );
        return Err(
          AuthFailure(
            'Terlalu banyak percobaan PIN salah. Tunggu $lockSeconds detik.',
            code: 'pin_locked',
            remainingCooldownSeconds: lockSeconds,
          ),
        );
      }

      await _localDataSource.updateOwnerPinSecurity(
        staffId: bundle.owner.id,
        failedPinAttempts: nextAttempts,
        pinLockedUntil: null,
        updatedAt: now.toIso8601String(),
      );

      final remainingAttempts =
          PinCryptoService.maxFailedAttempts - nextAttempts;
      return Err(
        AuthFailure(
          'PIN salah. Sisa percobaan: $remainingAttempts kali.',
          code: 'invalid_pin',
        ),
      );
    } catch (e) {
      return Err(
        DatabaseFailure(
          'Gagal memverifikasi PIN lokal: $e',
          code: 'db_verify_pin_failed',
        ),
      );
    }
  }

  @override
  Future<Result<bool>> verifyRecoveryKey({required String recoveryKey}) async {
    try {
      final bundle = await _localDataSource.getActiveAccount();
      if (bundle == null) {
        return const Err(
          NotFoundFailure(
            'Profil toko lokal belum ditemukan.',
            code: 'account_not_found',
          ),
        );
      }

      final normalized = _crypto.normalizeRecoveryKey(recoveryKey);
      final isValid = await _crypto.verifySecret(
        secret: normalized,
        salt: bundle.owner.recoveryKeySalt,
        storedHash: bundle.owner.recoveryKeyHash,
      );

      if (!isValid) {
        return const Err(
          AuthFailure(
            'Kode pemulihan tidak cocok. Periksa kembali catatan Anda.',
            code: 'invalid_recovery_key',
          ),
        );
      }

      return const Success(true);
    } catch (e) {
      return Err(
        DatabaseFailure(
          'Gagal memverifikasi kode pemulihan: $e',
          code: 'db_verify_recovery_failed',
        ),
      );
    }
  }

  @override
  Future<Result<LocalAccountSession>> resetOwnerPinWithRotation({
    required String recoveryKey,
    required String newPin,
    required String newRecoveryKey,
  }) async {
    try {
      final bundle = await _localDataSource.getActiveAccount();
      if (bundle == null) {
        return const Err(
          NotFoundFailure(
            'Profil toko lokal belum ditemukan.',
            code: 'account_not_found',
          ),
        );
      }

      final normalizedInput = _crypto.normalizeRecoveryKey(recoveryKey);
      final isValid = await _crypto.verifySecret(
        secret: normalizedInput,
        salt: bundle.owner.recoveryKeySalt,
        storedHash: bundle.owner.recoveryKeyHash,
      );

      if (!isValid) {
        return const Err(
          AuthFailure(
            'Kode pemulihan tidak cocok.',
            code: 'invalid_recovery_key',
          ),
        );
      }

      final newPinSalt = _crypto.generateSalt();
      final newPinHash = await _crypto.hashSecret(newPin, newPinSalt);

      final normalizedRotatedKey = _crypto.normalizeRecoveryKey(newRecoveryKey);
      final newRecoverySalt = _crypto.generateSalt();
      final newRecoveryHash = await _crypto.hashSecret(
        normalizedRotatedKey,
        newRecoverySalt,
      );

      final updatedBundle = await _localDataSource.updateOwnerCredentials(
        staffId: bundle.owner.id,
        pinHash: newPinHash,
        pinSalt: newPinSalt,
        recoveryKeyHash: newRecoveryHash,
        recoveryKeySalt: newRecoverySalt,
        updatedAt: _nowUtc().toIso8601String(),
      );

      return Success(updatedBundle.toEntity());
    } catch (e) {
      return Err(
        DatabaseFailure(
          'Gagal memperbarui PIN dan kode pemulihan: $e',
          code: 'db_reset_pin_failed',
        ),
      );
    }
  }

  int _clampCooldownSeconds(Duration diff) {
    final maxSeconds = PinCryptoService.cooldownDuration.inSeconds;
    final ceilSeconds = (diff.inMilliseconds / 1000).ceil();
    if (ceilSeconds < 1) return 1;
    if (ceilSeconds > maxSeconds) return maxSeconds;
    return ceilSeconds;
  }

  bool _isCooldownExpired(String? lockedUntilRaw, DateTime now) {
    if (lockedUntilRaw == null || lockedUntilRaw.isEmpty) return false;
    final lockedUntil = DateTime.tryParse(lockedUntilRaw)?.toUtc();
    if (lockedUntil == null) return true;
    return !lockedUntil.isAfter(now);
  }
}
