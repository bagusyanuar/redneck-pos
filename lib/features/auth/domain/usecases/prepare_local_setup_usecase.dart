import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

/// Validates store setup and 2-step 6-digit PIN inputs, then produces an
/// in-memory [SetupDraft] with a fresh Recovery Key (`RDN-XXXX-XXXX`) before
/// final SQLite commit on `RecoveryKeyPage`.
class PrepareLocalSetupUseCase {
  const PrepareLocalSetupUseCase(this._crypto);

  static const String defaultOutletName = 'Outlet Utama';
  static const String defaultDeviceCode = 'K1';

  final PinCryptoService _crypto;

  Result<SetupDraft> call({
    required String storeName,
    String? outletName,
    String? deviceCode,
    required String pin,
    required String confirmPin,
  }) {
    final trimmedStore = storeName.trim();
    if (trimmedStore.isEmpty) {
      return const Err(
        ValidationFailure(
          'Nama toko wajib diisi.',
          code: 'store_name_required',
        ),
      );
    }

    if (!_crypto.isValidPinFormat(pin)) {
      return const Err(
        ValidationFailure(
          'PIN harus terdiri dari 6 digit angka.',
          code: 'invalid_pin_format',
        ),
      );
    }

    if (pin != confirmPin) {
      return const Err(
        ValidationFailure(
          'Konfirmasi PIN tidak cocok. Silakan ulangi.',
          code: 'pin_mismatch',
        ),
      );
    }

    final resolvedOutlet = (outletName ?? '').trim();
    final resolvedDevice = (deviceCode ?? '').trim().toUpperCase();

    return Success(
      SetupDraft(
        storeName: trimmedStore,
        outletName: resolvedOutlet.isEmpty ? defaultOutletName : resolvedOutlet,
        deviceCode: resolvedDevice.isEmpty ? defaultDeviceCode : resolvedDevice,
        pin: pin,
        recoveryKey: _crypto.generateRecoveryKey(),
      ),
    );
  }
}
