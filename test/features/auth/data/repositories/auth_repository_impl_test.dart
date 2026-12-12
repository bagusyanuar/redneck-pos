import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/database/app_database.dart';
import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:redneck_pos/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

void main() {
  late AppDatabase db;
  late DateTime fakeNow;
  late AuthRepositoryImpl repository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeNow = DateTime.utc(2026, 12, 12, 4, 0, 0);
    repository = AuthRepositoryImpl(
      localDataSource: AuthLocalDataSourceImpl.withDatabase(db),
      cryptoService: PinCryptoService(
        iterations: 200,
        useIsolate: false,
        random: Random(99),
      ),
      nowUtc: () => fakeNow,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('AuthRepositoryImpl (SQLite)', () {
    test('commits initial setup atomically and emits stream updates', () async {
      final initial = await repository.getActiveAccount();
      expect(initial.dataOrNull, isNull);

      final setupResult = await repository.commitInitialLocalSetup(
        storeName: 'Kedai Kopi Senja',
        outletName: 'Outlet Utama',
        deviceCode: 'K1',
        pin: '482917',
        recoveryKey: 'RDN-4K9P-7M2X',
      );

      expect(setupResult.isSuccess, isTrue);
      final session = setupResult.dataOrNull!;
      expect(session.tenant.storeName, 'Kedai Kopi Senja');
      expect(session.tenant.authState, 'local_anonymous');
      expect(session.tenant.planTier, 'lite');
      expect(session.owner.pinHash, isNot('482917'));
      expect(session.owner.recoveryKeyHash, isNot('RDN-4K9P-7M2X'));

      final emitted = await repository.watchActiveAccount().first;
      expect(emitted?.tenant.id, session.tenant.id);
    });

    test(
      'enforces persisted 5-attempt 30s cooldown and recovers after expiry',
      () async {
        await repository.commitInitialLocalSetup(
          storeName: 'Kedai Kopi Senja',
          outletName: 'Outlet Utama',
          deviceCode: 'K1',
          pin: '482917',
          recoveryKey: 'RDN-4K9P-7M2X',
        );

        for (var attempt = 1; attempt <= 4; attempt++) {
          final wrong = await repository.verifyOwnerPin(pin: '000000');
          final failure = wrong.failureOrNull as AuthFailure;
          expect(failure.code, 'invalid_pin');
          expect(failure.remainingCooldownSeconds, 0);
        }

        final fifth = await repository.verifyOwnerPin(pin: '000000');
        final lockFailure = fifth.failureOrNull as AuthFailure;
        expect(lockFailure.code, 'pin_locked');
        expect(lockFailure.remainingCooldownSeconds, 30);

        // Even correct PIN is blocked while inside cooldown window.
        fakeNow = fakeNow.add(const Duration(seconds: 10));
        final blockedRightPin = await repository.verifyOwnerPin(pin: '482917');
        final duringLock = blockedRightPin.failureOrNull as AuthFailure;
        expect(duringLock.code, 'pin_locked');
        expect(duringLock.remainingCooldownSeconds, 20);

        // After 30s expires, valid PIN unlocks and resets failedPinAttempts.
        fakeNow = fakeNow.add(const Duration(seconds: 21));
        final unlocked = await repository.verifyOwnerPin(pin: '482917');
        expect(unlocked.isSuccess, isTrue);
        expect(unlocked.dataOrNull!.owner.failedPinAttempts, 0);
        expect(unlocked.dataOrNull!.owner.pinLockedUntil, isNull);
      },
    );

    test('resets PIN and rotates recovery key atomically', () async {
      await repository.commitInitialLocalSetup(
        storeName: 'Kedai Kopi Senja',
        outletName: 'Outlet Utama',
        deviceCode: 'K1',
        pin: '482917',
        recoveryKey: 'RDN-4K9P-7M2X',
      );

      // Wrong recovery key fails cleanly.
      final wrongKey = await repository.verifyRecoveryKey(
        recoveryKey: 'RDN-9999-9999',
      );
      expect(wrongKey.failureOrNull?.code, 'invalid_recovery_key');

      // Case-insensitive and hyphenless input succeeds.
      final validKey = await repository.verifyRecoveryKey(
        recoveryKey: ' rdn4k9p7m2x ',
      );
      expect(validKey.dataOrNull, isTrue);

      final reset = await repository.resetOwnerPinWithRotation(
        recoveryKey: 'rdn 4k9p 7m2x',
        newPin: '739104',
        newRecoveryKey: 'RDN-7X3M-2P9K',
      );
      expect(reset.isSuccess, isTrue);

      // Old PIN and old recovery key no longer verify; new ones verify.
      expect((await repository.verifyOwnerPin(pin: '482917')).isErr, isTrue);
      expect(
        (await repository.verifyOwnerPin(pin: '739104')).isSuccess,
        isTrue,
      );
      expect(
        (await repository.verifyRecoveryKey(recoveryKey: 'RDN-4K9P-7M2X'))
            .isErr,
        isTrue,
      );
      expect(
        (await repository.verifyRecoveryKey(recoveryKey: 'RDN-7X3M-2P9K'))
            .isSuccess,
        isTrue,
      );
    });
  });
}
