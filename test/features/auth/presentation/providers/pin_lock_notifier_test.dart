import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/database/app_database.dart';
import 'package:redneck_pos/core/database/database_provider.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/providers/pin_lock_notifier.dart';

void main() {
  group('PinLockNotifier', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWith((ref) async => db),
          pinCryptoServiceProvider.overrideWithValue(
            PinCryptoService(
              iterations: 100,
              useIsolate: false,
              random: Random(11),
            ),
          ),
        ],
      );

      await container
          .read(authRepositoryProvider)
          .commitInitialLocalSetup(
            storeName: 'Kedai Kopi Senja',
            outletName: 'Outlet Utama',
            deviceCode: 'K1',
            pin: '482917',
            recoveryKey: 'RDN-4K9P-7M2X',
          );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('triggers 30s cooldown on 5th failure, unlocks on valid PIN, and locks non-destructively', () async {
      final notifier = container.read(pinLockNotifierProvider.notifier);

      for (var i = 0; i < 4; i++) {
        final ok = await notifier.submitPin('000000');
        expect(ok, isFalse);
        expect(container.read(pinLockNotifierProvider).isLockedOut, isFalse);
      }

      final fifth = await notifier.submitPin('000000');
      expect(fifth, isFalse);
      final lockedState = container.read(pinLockNotifierProvider);
      expect(lockedState.isLockedOut, isTrue);
      expect(lockedState.cooldownSeconds, 30);

      // Simulate persisted cooldown expiry directly in DB and clear local lock.
      final active =
          (await container.read(authRepositoryProvider).getActiveAccount())
              .dataOrNull!;
      await (db.update(
        db.staffProfiles,
      )..where((t) => t.id.equals(active.owner.id))).write(
        StaffProfilesCompanion(
          pinLockedUntil: Value(
            DateTime.now()
                .toUtc()
                .subtract(const Duration(seconds: 1))
                .toIso8601String(),
          ),
        ),
      );
      final refreshed =
          (await container.read(authRepositoryProvider).getActiveAccount())
              .dataOrNull!;
      notifier.syncPersistedLockState(refreshed);
      expect(container.read(pinLockNotifierProvider).isLockedOut, isFalse);

      final unlocked = await notifier.submitPin('482917');
      expect(unlocked, isTrue);
      expect(container.read(pinLockNotifierProvider).isUnlocked, isTrue);

      notifier.lockSession();
      expect(container.read(pinLockNotifierProvider).isUnlocked, isFalse);
      // Local SQLite data remains intact.
      final stillExists = await container
          .read(authRepositoryProvider)
          .getActiveAccount();
      expect(stillExists.dataOrNull?.tenant.storeName, 'Kedai Kopi Senja');
    });
  });
}
