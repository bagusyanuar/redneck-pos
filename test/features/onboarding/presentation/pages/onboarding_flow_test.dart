import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/auth/data/datasources/auth_mock_datasource.dart';
import 'package:redneck_pos/features/auth/data/models/device_model.dart';
import 'package:redneck_pos/features/auth/data/models/local_account_bundle_model.dart';
import 'package:redneck_pos/features/auth/data/models/outlet_model.dart';
import 'package:redneck_pos/features/auth/data/models/staff_profile_model.dart';
import 'package:redneck_pos/features/auth/data/models/tenant_model.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/store_setup_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/pos_placeholder_page.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/splash_page.dart';

Widget _buildTestApp({
  required Widget home,
  AuthMockDataSourceImpl? mockDataSource,
}) {
  final source = mockDataSource ?? AuthMockDataSourceImpl();
  return ProviderScope(
    overrides: [authLocalDataSourceProvider.overrideWithValue(source)],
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

AuthMockDataSourceImpl _seededMockSource() {
  const now = '2026-12-12T04:00:00.000Z';
  return AuthMockDataSourceImpl(
    initialAccount: const LocalAccountBundleModel(
      tenant: TenantModel(
        id: 't1',
        storeName: 'Kedai Kopi Senja',
        planTier: 'lite',
        authState: 'local_anonymous',
        createdAt: now,
        updatedAt: now,
      ),
      outlet: OutletModel(
        id: 'o1',
        tenantId: 't1',
        name: 'Outlet Utama',
        createdAt: now,
        updatedAt: now,
      ),
      device: DeviceModel(
        id: 'd1',
        tenantId: 't1',
        outletId: 'o1',
        deviceCode: 'K1',
        createdAt: now,
        updatedAt: now,
      ),
      owner: StaffProfileModel(
        id: 's1',
        tenantId: 't1',
        outletId: 'o1',
        name: 'Owner',
        role: 'owner',
        pinHash: 'h',
        pinSalt: 's',
        recoveryKeyHash: 'rh',
        recoveryKeySalt: 'rs',
        failedPinAttempts: 0,
        pinLockedUntil: null,
        createdAt: now,
        updatedAt: now,
      ),
    ),
  );
}

void main() {
  group('SplashPage', () {
    testWidgets(
      'uses light theme by default and navigates to OnboardingPage when unconfigured',
      (tester) async {
        await tester.pumpWidget(
          _buildTestApp(
            home: const SplashPage(splashDuration: Duration(milliseconds: 100)),
          ),
        );

        final splashContext = tester.element(find.byType(SplashPage));
        expect(Theme.of(splashContext).brightness, Brightness.light);
        expect(find.text('Redneck POS'), findsOneWidget);

        final splashCenterX = tester.getCenter(find.byType(SplashPage)).dx;
        final titleCenterX = tester.getCenter(find.text('Redneck POS')).dx;
        expect(titleCenterX, moreOrLessEquals(splashCenterX, epsilon: 1.0));

        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(OnboardingPage), findsOneWidget);
      },
    );

    testWidgets(
      'skips OnboardingPage and navigates directly to PinLockPage when configured',
      (tester) async {
        await tester.pumpWidget(
          _buildTestApp(
            mockDataSource: _seededMockSource(),
            home: const SplashPage(splashDuration: Duration(milliseconds: 100)),
          ),
        );

        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();

        expect(find.byType(PinLockPage), findsOneWidget);
        expect(find.text('Kedai Kopi Senja'), findsOneWidget);
      },
    );
  });

  group('OnboardingPage', () {
    testWidgets('advances through all slides to StoreSetupPage', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(home: const OnboardingPage()));

      expect(
        find.text('Kasir Cepat, Tetap Jalan Tanpa Internet'),
        findsOneWidget,
      );
      expect(find.text('Tersimpan Offline'), findsOneWidget);
      expect(find.text('01 / 03'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('Pesanan Meja & Bungkus Lebih Rapi'), findsOneWidget);
      expect(find.text('02 / 03'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('Mulai Gratis, Tumbuh ke Cloud'), findsOneWidget);
      expect(find.text('Mulai Sekarang'), findsOneWidget);
      expect(find.text('03 / 03'), findsOneWidget);

      await tester.tap(find.text('Mulai Sekarang'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(StoreSetupPage), findsOneWidget);
      expect(find.text('Siapkan Profil Toko'), findsOneWidget);
    });

    testWidgets('Lewati skips straight to StoreSetupPage', (tester) async {
      await tester.pumpWidget(_buildTestApp(home: const OnboardingPage()));

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(StoreSetupPage), findsOneWidget);
    });
  });

  group('PosPlaceholderPage', () {
    testWidgets('toggles light/dark theme and restarts onboarding', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(home: const PosPlaceholderPage()));

      final initialContext = tester.element(find.byType(PosPlaceholderPage));
      expect(Theme.of(initialContext).brightness, Brightness.light);

      await tester.tap(find.byTooltip('Gunakan Tema Gelap'));
      await tester.pumpAndSettle();

      final darkContext = tester.element(find.byType(PosPlaceholderPage));
      expect(Theme.of(darkContext).brightness, Brightness.dark);

      await tester.ensureVisible(find.text('Ulangi Onboarding'));
      await tester.tap(find.text('Ulangi Onboarding'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.byType(OnboardingPage), findsOneWidget);
    });
  });
}
