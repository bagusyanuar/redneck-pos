import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';

/// Commits a confirmed [SetupDraft] atomically to local SQLite once the owner
/// checks the Recovery Key acknowledgment on `RecoveryKeyPage`.
class CommitLocalSetupUseCase {
  const CommitLocalSetupUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<LocalAccountSession>> call({
    required SetupDraft draft,
    required bool hasAcknowledgedRecoveryKey,
  }) async {
    if (!hasAcknowledgedRecoveryKey) {
      return const Err(
        ValidationFailure(
          'Centang konfirmasi penyimpanan kode pemulihan terlebih dahulu.',
          code: 'recovery_key_not_acknowledged',
        ),
      );
    }

    return _repository.commitInitialLocalSetup(
      storeName: draft.storeName,
      outletName: draft.outletName,
      deviceCode: draft.deviceCode,
      pin: draft.pin,
      recoveryKey: draft.recoveryKey,
    );
  }
}
