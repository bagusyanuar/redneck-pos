import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';
import 'package:redneck_pos/features/auth/domain/entities/device_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/domain/entities/outlet_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/staff_profile.dart';
import 'package:redneck_pos/features/auth/domain/entities/tenant_profile.dart';
import 'package:redneck_pos/features/auth/domain/repositories/auth_repository.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';
import 'package:redneck_pos/features/auth/domain/usecases/commit_local_setup_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/prepare_local_setup_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/reset_owner_pin_usecase.dart';
import 'package:redneck_pos/features/auth/domain/usecases/verify_owner_pin_usecase.dart';

LocalAccountSession _fakeSession() {
  final now = DateTime.utc(2026, 12, 12);
  return LocalAccountSession(
    tenant: TenantProfile(
      id: 't1',
      storeName: 'Kedai Kopi Senja',
      planTier: 'lite',
      authState: 'local_anonymous',
      createdAt: now,
      updatedAt: now,
    ),
    outlet: OutletProfile(
      id: 'o1',
      tenantId: 't1',
      name: 'Outlet Utama',
      createdAt: now,
      updatedAt: now,
    ),
    device: DeviceProfile(
      id: 'd1',
      tenantId: 't1',
      outletId: 'o1',
      deviceCode: 'K1',
      createdAt: now,
      updatedAt: now,
    ),
    owner: StaffProfile(
      id: 's1',
      tenantId: 't1',
      outletId: 'o1',
      name: 'Owner',
      role: 'owner',
      pinHash: 'hash',
      pinSalt: 'salt',
      recoveryKeyHash: 'rhash',
      recoveryKeySalt: 'rsalt',
      failedPinAttempts: 0,
      pinLockedUntil: null,
      createdAt: now,
      updatedAt: now,
    ),
  );
}

class _FakeAuthRepository implements AuthRepository {
  String? lastRotatedRecoveryKey;
  bool committed = false;

  @override
  Future<Result<LocalAccountSession>> commitInitialLocalSetup({
    required String storeName,
    required String outletName,
    required String deviceCode,
    required String pin,
    required String recoveryKey,
  }) async {
    committed = true;
    return Success(_fakeSession());
  }

  @override
  Future<Result<LocalAccountSession?>> getActiveAccount() async =>
      Success(_fakeSession());

  @override
  Future<Result<LocalAccountSession>> resetOwnerPinWithRotation({
    required String recoveryKey,
    required String newPin,
    required String newRecoveryKey,
  }) async {
    lastRotatedRecoveryKey = newRecoveryKey;
    return Success(_fakeSession());
  }

  @override
  Future<Result<LocalAccountSession>> verifyOwnerPin({
    required String pin,
  }) async => Success(_fakeSession());

  @override
  Future<Result<bool>> verifyRecoveryKey({required String recoveryKey}) async =>
      const Success(true);

  @override
  Stream<LocalAccountSession?> watchActiveAccount() =>
      Stream.value(_fakeSession());
}

void main() {
  late PinCryptoService crypto;
  late _FakeAuthRepository repo;

  setUp(() {
    crypto = PinCryptoService(
      iterations: 200,
      useIsolate: false,
      random: Random(7),
    );
    repo = _FakeAuthRepository();
  });

  group('PrepareLocalSetupUseCase', () {
    test(
      'rejects blank store name and PIN mismatch, and defaults outlet/device',
      () {
        final useCase = PrepareLocalSetupUseCase(crypto);

        final emptyStore = useCase(
          storeName: '   ',
          pin: '482917',
          confirmPin: '482917',
        );
        expect(emptyStore.failureOrNull, isA<ValidationFailure>());

        final mismatch = useCase(
          storeName: 'Kedai Senja',
          pin: '482917',
          confirmPin: '482918',
        );
        expect(mismatch.failureOrNull?.code, 'pin_mismatch');

        final valid = useCase(
          storeName: '  Kedai Kopi Senja  ',
          outletName: ' ',
          deviceCode: '',
          pin: '482917',
          confirmPin: '482917',
        );
        expect(valid.isSuccess, isTrue);
        final draft = valid.dataOrNull!;
        expect(draft.storeName, 'Kedai Kopi Senja');
        expect(draft.outletName, 'Outlet Utama');
        expect(draft.deviceCode, 'K1');
        expect(crypto.isValidRecoveryKeyFormat(draft.recoveryKey), isTrue);
      },
    );
  });

  group('CommitLocalSetupUseCase', () {
    test(
      'requires acknowledgment checkbox before committing to repository',
      () async {
        final useCase = CommitLocalSetupUseCase(repo);
        const draft = SetupDraft(
          storeName: 'Kedai Senja',
          outletName: 'Outlet Utama',
          deviceCode: 'K1',
          pin: '482917',
          recoveryKey: 'RDN-4K9P-7M2X',
        );

        final denied = await useCase(
          draft: draft,
          hasAcknowledgedRecoveryKey: false,
        );
        expect(denied.failureOrNull?.code, 'recovery_key_not_acknowledged');
        expect(repo.committed, isFalse);

        final ok = await useCase(
          draft: draft,
          hasAcknowledgedRecoveryKey: true,
        );
        expect(ok.isSuccess, isTrue);
        expect(repo.committed, isTrue);
      },
    );
  });

  group('VerifyOwnerPinUseCase & ResetOwnerPinUseCase', () {
    test('validates PIN format and rotates recovery key on reset', () async {
      final verifyUseCase = VerifyOwnerPinUseCase(repo, crypto);
      final badPin = await verifyUseCase('123');
      expect(badPin.failureOrNull?.code, 'invalid_pin_format');

      final goodPin = await verifyUseCase('482917');
      expect(goodPin.isSuccess, isTrue);

      final resetUseCase = ResetOwnerPinUseCase(repo, crypto);
      final badKey = await resetUseCase.verifyKey('INVALID');
      expect(badKey.failureOrNull?.code, 'invalid_recovery_key_format');

      final resetResult = await resetUseCase.resetWithNewPin(
        recoveryKey: 'RDN-4K9P-7M2X',
        newPin: '739104',
        confirmPin: '739104',
      );
      expect(resetResult.isSuccess, isTrue);
      final rotated = resetResult.dataOrNull!.newRecoveryKey;
      expect(rotated, isNot('RDN-4K9P-7M2X'));
      expect(rotated, repo.lastRotatedRecoveryKey);
    });
  });
}
