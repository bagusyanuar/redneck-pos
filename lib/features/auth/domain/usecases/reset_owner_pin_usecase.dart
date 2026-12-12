import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

/// Outcome returned when resetting the owner PIN, carrying the updated session
/// and the newly rotated one-time Recovery Key.
class ResetOwnerPinResult {
  const ResetOwnerPinResult({
    required this.session,
    required this.newRecoveryKey,
  });

  final LocalAccountSession session;
  final String newRecoveryKey;
}

/// Validates recovery key and new 6-digit PIN inputs, then atomically updates
/// the owner PIN and rotates the one-time Recovery Key.
class ResetOwnerPinUseCase {
  const ResetOwnerPinUseCase(this._repository, this._crypto);

  final AuthRepository _repository;
  final PinCryptoService _crypto;

  Future<Result<bool>> verifyKey(String recoveryKey) async {
    if (!_crypto.isValidRecoveryKeyFormat(recoveryKey)) {
      return const Err(
        ValidationFailure(
          'Format kode pemulihan tidak valid. Contoh: RDN-4K9P-7M2X.',
          code: 'invalid_recovery_key_format',
        ),
      );
    }

    return _repository.verifyRecoveryKey(recoveryKey: recoveryKey);
  }

  Future<Result<ResetOwnerPinResult>> resetWithNewPin({
    required String recoveryKey,
    required String newPin,
    required String confirmPin,
  }) async {
    if (!_crypto.isValidRecoveryKeyFormat(recoveryKey)) {
      return const Err(
        ValidationFailure(
          'Format kode pemulihan tidak valid.',
          code: 'invalid_recovery_key_format',
        ),
      );
    }

    if (!_crypto.isValidPinFormat(newPin)) {
      return const Err(
        ValidationFailure(
          'PIN baru harus terdiri dari 6 digit angka.',
          code: 'invalid_pin_format',
        ),
      );
    }

    if (newPin != confirmPin) {
      return const Err(
        ValidationFailure(
          'Konfirmasi PIN baru tidak cocok. Silakan ulangi.',
          code: 'pin_mismatch',
        ),
      );
    }

    final rotatedKey = _crypto.generateRecoveryKey();
    final result = await _repository.resetOwnerPinWithRotation(
      recoveryKey: recoveryKey,
      newPin: newPin,
      newRecoveryKey: rotatedKey,
    );

    return result.fold(
      onSuccess: (session) => Success(
        ResetOwnerPinResult(session: session, newRecoveryKey: rotatedKey),
      ),
      onError: Err.new,
    );
  }
}
