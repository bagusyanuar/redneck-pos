import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_mock_datasource.dart';
import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';
import 'package:redneck_pos/features/auth/presentation/pages/create_pin_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_recovery_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/recovery_key_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/store_setup_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/cashier_catalog_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/store_hub_page.dart';

Widget _buildAuthTestApp({
  required AuthMockDataSourceImpl dataSource,
  required PinCryptoService crypto,
  required Widget home,
}) {
  return ProviderScope(
    overrides: [
      authLocalDataSourceProvider.overrideWithValue(dataSource),
      pinCryptoServiceProvider.overrideWithValue(crypto),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final mode = ref.watch(themeModeProvider);
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: home,
        );
      },
    ),
  );
}

Future<void> _tapPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final digitFinder = find.text(digit).last;
    await tester.ensureVisible(digitFinder);
    await tester.tap(digitFinder);
    await tester.pump();
  }
}

void main() {
  late AuthMockDataSourceImpl dataSource;
  late PinCryptoService crypto;

  setUp(() {
    dataSource = AuthMockDataSourceImpl();
    crypto = PinCryptoService(
      iterations: 100,
      useIsolate: false,
      random: Random(42),
    );
  });

  tearDown(() {
    dataSource.dispose();
  });

  group(
    'StoreSetup -> CreatePin -> RecoveryKey -> PosPlaceholder -> PinLock',
    () {
      testWidgets(
        'completes one-time setup, locks back to PinLockPage, and unlocks',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildAuthTestApp(
              dataSource: dataSource,
              crypto: crypto,
              home: const StoreSetupPage(),
            ),
          );

          // Empty store name triggers validation error.
          await tester.tap(
            find.byKey(const ValueKey('continue_to_pin_button')),
          );
          await tester.pump();
          expect(find.text('Nama toko wajib diisi.'), findsOneWidget);

          // Enter store name & expand optional settings.
          await tester.enterText(
            find.byKey(const ValueKey('store_name_field')),
            'Kedai Kopi Senja',
          );
          await tester.tap(find.byKey(const ValueKey('advanced_toggle')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('outlet_name_field')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('device_code_field')),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const ValueKey('continue_to_pin_button')),
          );
          await tester.pumpAndSettle();
          expect(find.byType(CreatePinPage), findsOneWidget);

          // Enter weak PIN first -> shows non-blocking warning on Step 2.
          await _tapPin(tester, '123456');
          await tester.pump();
          expect(find.text('Konfirmasi PIN Pemilik'), findsOneWidget);
          expect(find.textContaining('mudah ditebak'), findsOneWidget);

          // Mismatch clears confirmation and shows inline error.
          await _tapPin(tester, '654321');
          await tester.pump();
          expect(
            find.text('Konfirmasi PIN tidak cocok. Silakan ulangi.'),
            findsNWidgets(2),
          );

          // Wait out toast timer before navigating.
          await tester.pump(const Duration(seconds: 4));

          // Go back to Step 1 and enter strong PIN.
          await tester.tap(find.text('Ubah PIN Pertama'));
          await tester.pump();
          await _tapPin(tester, '482917');
          await tester.pump();
          await _tapPin(tester, '482917');
          await tester.pumpAndSettle();

          expect(find.byType(RecoveryKeyPage), findsOneWidget);
          final keyTextWidget = tester.widget<SelectableText>(
            find.byKey(const ValueKey('recovery_key_text')),
          );
          final generatedKey = keyTextWidget.data!;
          expect(generatedKey, startsWith('RDN-'));

          // Primary CTA stays disabled before checkbox is checked.
          await tester.tap(find.byKey(const ValueKey('enter_pos_button')));
          await tester.pump();
          expect(find.byType(RecoveryKeyPage), findsOneWidget);

          // Copy code + check acknowledgment + enter POS.
          await tester.tap(
            find.byKey(const ValueKey('copy_recovery_key_button')),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 4));

          await tester.tap(
            find.byKey(const ValueKey('acknowledge_key_checkbox')),
          );
          await tester.pump();
          await tester.tap(find.byKey(const ValueKey('enter_pos_button')));
          await tester.pumpAndSettle();

          expect(find.byType(CashierCatalogPage), findsOneWidget);
          expect(find.text('Kedai Kopi Senja'), findsOneWidget);

          // Lock POS via StoreHubPage -> returns to PinLockPage with saved Store Name & zero data loss.
          await tester.tap(
            find.byKey(const ValueKey('cashier_settings_button')),
          );
          await tester.pumpAndSettle();
          expect(find.byType(StoreHubPage), findsOneWidget);

          await tester.ensureVisible(
            find.byKey(const ValueKey('hub_lock_cashier_tile')),
          );
          await tester.tap(find.byKey(const ValueKey('hub_lock_cashier_tile')));
          await tester.pumpAndSettle();
          expect(find.byType(PinLockPage), findsOneWidget);
          expect(find.text('Kedai Kopi Senja'), findsOneWidget);
          expect(find.text('Mode Lite • Lokal'), findsOneWidget);

          // Unlock with saved PIN.
          await _tapPin(tester, '482917');
          await tester.pumpAndSettle();
          expect(find.byType(CashierCatalogPage), findsOneWidget);
        },
      );
    },
  );

  group('PinLockPage cooldown & PinRecoveryPage rotation', () {
    testWidgets(
      'shows 30s cooldown after 5 wrong PINs and resets PIN via recovery key',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildAuthTestApp(
            dataSource: dataSource,
            crypto: crypto,
            home: const PinLockPage(),
          ),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(PinLockPage)),
        );
        await container
            .read(authRepositoryProvider)
            .commitInitialLocalSetup(
              storeName: 'Warung Bakso Jaya',
              outletName: 'Outlet Utama',
              deviceCode: 'K1',
              pin: '482917',
              recoveryKey: 'RDN-4K9P-7M2X',
            );
        await tester.pumpAndSettle();

        expect(find.text('Warung Bakso Jaya'), findsOneWidget);

        // 5 consecutive wrong PINs trigger 30s cooldown.
        for (var i = 0; i < 5; i++) {
          await _tapPin(tester, '111111');
          await tester.pump();
        }
        expect(find.textContaining('Coba lagi dalam 30 dtk'), findsOneWidget);

        // Navigate to Forgot PIN recovery flow.
        await tester.tap(find.byKey(const ValueKey('forgot_pin_button')));
        await tester.pumpAndSettle();
        expect(find.byType(PinRecoveryPage), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('recovery_key_input')),
          'rdn4k9p7m2x',
        );
        await tester.tap(
          find.byKey(const ValueKey('verify_recovery_key_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Buat PIN Baru (6 Digit)'), findsOneWidget);
        await _tapPin(tester, '739104');
        await tester.pump();
        expect(find.text('Konfirmasi PIN Baru'), findsOneWidget);
        await _tapPin(tester, '739104');
        await tester.pumpAndSettle();

        // Rotated recovery key displayed on RecoveryKeyPage.
        expect(find.byType(RecoveryKeyPage), findsOneWidget);
        final rotatedText = tester.widget<SelectableText>(
          find.byKey(const ValueKey('recovery_key_text')),
        );
        expect(rotatedText.data, isNot('RDN-4K9P-7M2X'));

        await tester.tap(
          find.byKey(const ValueKey('acknowledge_key_checkbox')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('enter_pos_button')));
        await tester.pumpAndSettle();

        expect(find.byType(CashierCatalogPage), findsOneWidget);
        expect(find.text('Warung Bakso Jaya'), findsOneWidget);
      },
    );
  });

  group('PinDotsIndicator 6th-digit frame-by-frame animation', () {
    testWidgets(
      'clears 6 filled dots across 16ms animation frames with zero assertions',
      (tester) async {
        await tester.pumpWidget(
          _buildAuthTestApp(
            dataSource: dataSource,
            crypto: crypto,
            home: const CreatePinPage(
              storeName: 'Kedai Uji',
              outletName: 'Outlet Utama',
              deviceCode: 'K1',
            ),
          ),
        );

        await _tapPin(tester, '482917');
        for (var frame = 0; frame < 14; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }

        expect(tester.takeException(), isNull);
        expect(find.text('Konfirmasi PIN Pemilik'), findsOneWidget);
      },
    );
  });
}
