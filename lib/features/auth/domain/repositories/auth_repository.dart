import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';

/// Repository contract managing offline-first Lite tenant setup, daily
/// owner PIN verification, persisted brute-force cooldowns, and PIN recovery.
abstract interface class AuthRepository {
  /// Returns the configured local store and owner profile, or `null` when
  /// running on a fresh install before setup completion.
  Future<Result<LocalAccountSession?>> getActiveAccount();

  /// Reactively observes changes to the active local account session.
  Stream<LocalAccountSession?> watchActiveAccount();

  /// Atomically persists the initial store, outlet, device, and owner PIN +
  /// recovery key hashes once the merchant confirms saving their key.
  Future<Result<LocalAccountSession>> commitInitialLocalSetup({
    required String storeName,
    required String outletName,
    required String deviceCode,
    required String pin,
    required String recoveryKey,
  });

  /// Verifies the 6-digit owner [pin] against local PBKDF2 hashes, enforcing
  /// persisted brute-force cooldowns after 5 consecutive failures.
  Future<Result<LocalAccountSession>> verifyOwnerPin({required String pin});

  /// Verifies a normalized [recoveryKey] against the stored recovery hash.
  Future<Result<bool>> verifyRecoveryKey({required String recoveryKey});

  /// Verifies [recoveryKey], updates the owner's PIN to [newPin], resets
  /// failed attempt counters, and rotates to [newRecoveryKey] atomically.
  Future<Result<LocalAccountSession>> resetOwnerPinWithRotation({
    required String recoveryKey,
    required String newPin,
    required String newRecoveryKey,
  });
}
