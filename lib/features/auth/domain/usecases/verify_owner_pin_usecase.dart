import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

/// Validates 6-digit PIN format and delegates offline owner verification to
/// [AuthRepository].
class VerifyOwnerPinUseCase {
  const VerifyOwnerPinUseCase(this._repository, this._crypto);

  final AuthRepository _repository;
  final PinCryptoService _crypto;

  Future<Result<LocalAccountSession>> call(String pin) async {
    if (!_crypto.isValidPinFormat(pin)) {
      return const Err(
        ValidationFailure(
          'PIN harus terdiri dari 6 digit angka.',
          code: 'invalid_pin_format',
        ),
      );
    }

    return _repository.verifyOwnerPin(pin: pin);
  }
}
