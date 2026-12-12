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
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/cashier_catalog_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/store_hub_page.dart';

AuthMockDataSourceImpl _seededSource() {
  const now = '2026-12-12T05:00:00.000Z';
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

Widget _buildTestApp(AuthMockDataSourceImpl source) {
  return ProviderScope(
    overrides: [authLocalDataSourceProvider.overrideWithValue(source)],
    child: Consumer(
      builder: (context, ref, _) {
        final mode = ref.watch(themeModeProvider);
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const CashierCatalogPage(),
        );
      },
    ),
  );
}

void main() {
  group('CashierCatalogPage & StoreHubPage', () {
    testWidgets(
      'renders top navbar, under-construction body, hub theme toggle, and locks back to PinLockPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

        // Top navbar displays saved Store Name, Outlet/Device code, and 2 actions.
        expect(find.text('Kedai Kopi Senja'), findsOneWidget);
        expect(find.text('Outlet Utama • K1'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('cashier_open_bills_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('cashier_settings_button')),
          findsOneWidget,
        );
        expect(find.text('Katalog Menu Lagi Disiapin'), findsOneWidget);

        // Tap Open Bill shortcut shows non-blocking toast.
        await tester.tap(
          find.byKey(const ValueKey('cashier_open_bills_button')),
        );
        await tester.pump();
        expect(
          find.text('Fitur Open Bill lagi disiapin nih, bentar lagi hadir!'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        // Tap Settings -> navigates to StoreHubPage.
        await tester.tap(find.byKey(const ValueKey('cashier_settings_button')));
        await tester.pumpAndSettle();
        expect(find.byType(StoreHubPage), findsOneWidget);
        expect(find.text('Kelola Menu & Add-On'), findsOneWidget);
        expect(find.text('Ringkasan & Laporan'), findsOneWidget);

        // Toggle dark theme in StoreHubPage.
        final lightContext = tester.element(find.byType(StoreHubPage));
        expect(Theme.of(lightContext).brightness, Brightness.light);

        await tester.ensureVisible(
          find.byKey(const ValueKey('hub_theme_switch')),
        );
        await tester.tap(find.byKey(const ValueKey('hub_theme_switch')));
        await tester.pumpAndSettle();

        final darkContext = tester.element(find.byType(StoreHubPage));
        expect(Theme.of(darkContext).brightness, Brightness.dark);

        // Lock cashier -> returns cleanly to PinLockPage.
        await tester.ensureVisible(
          find.byKey(const ValueKey('hub_lock_cashier_tile')),
        );
        await tester.tap(find.byKey(const ValueKey('hub_lock_cashier_tile')));
        await tester.pumpAndSettle();

        expect(find.byType(PinLockPage), findsOneWidget);
        expect(find.text('Kedai Kopi Senja'), findsOneWidget);
      },
    );
  });
}
