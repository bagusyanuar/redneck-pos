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
import 'package:redneck_pos/features/catalog/presentation/pages/menu_item_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/store_hub_page.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';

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

Widget _buildTestApp(
  AuthMockDataSourceImpl source, {
  CatalogMockNotifier Function()? catalogOverride,
}) {
  return ProviderScope(
    overrides: [
      authLocalDataSourceProvider.overrideWithValue(source),
      if (catalogOverride != null)
        catalogMockProvider.overrideWith(catalogOverride),
    ],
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

class _EmptyCatalogNotifier extends CatalogMockNotifier {
  @override
  CatalogMockState build() =>
      const CatalogMockState(categories: [], items: [], modifierGroups: []);
}

void main() {
  group('CashierCatalogPage & StoreHubPage', () {
    testWidgets(
      'renders top navbar, cashier grid filters, hub theme toggle, and locks back to PinLockPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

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
        expect(find.byKey(const ValueKey('cashier_menu_grid')), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

        // Filter by category chip (scroll horizontal chip strip if needed).
        final foodChip = find.byKey(
          const ValueKey('cashier_category_chip_cat-food'),
        );
        final chipScrollable = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          foodChip,
          120,
          scrollable: chipScrollable.first,
        );
        await tester.tap(foodChip);
        await tester.pumpAndSettle();
        expect(find.text('Nasi Goreng Kampung'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsNothing);

        // Search missing query -> reset filter.
        await tester.enterText(
          find.byKey(const ValueKey('cashier_search_field')),
          'Martabak',
        );
        await tester.pumpAndSettle();
        expect(find.text('Menu Nggak Ketemu Nih'), findsOneWidget);
        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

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

    testWidgets(
      'supports 1-tap plain add, variant/modifier option sheet, and sticky cart preview',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

        // Floating cart bar stays hidden while cart is empty.
        expect(
          find.byKey(const ValueKey('cashier_sticky_cart_bar')),
          findsNothing,
        );

        // Plain item (Croissant Butter, Rp 18.000) adds directly in 1 tap.
        final gridScrollable = find.descendant(
          of: find.byKey(const ValueKey('cashier_menu_grid')),
          matching: find.byType(Scrollable),
        );
        final plainCard = find.byKey(
          const ValueKey('cashier_menu_card_menu-6'),
        );
        await tester.scrollUntilVisible(
          plainCard,
          120,
          scrollable: gridScrollable,
        );
        await tester.ensureVisible(plainCard);
        await tester.pumpAndSettle();
        await tester.tap(plainCard);
        await tester.pumpAndSettle();

        expect(find.text('1x'), findsOneWidget);
        expect(find.text('1 item'), findsOneWidget);
        expect(find.text('Rp 18.000'), findsWidgets);

        final pillMaterial = find.descendant(
          of: find.byKey(const ValueKey('cashier_sticky_cart_bar')),
          matching: find.byType(Material),
        );
        final pillRect = tester.getRect(pillMaterial.first);
        expect(pillRect.left, greaterThan(0));
        expect(pillRect.right, lessThan(390));

        // Item with variants + add-ons (Kopi Susu Gula Aren) opens MenuOptionSheet.
        final coffeeCard = find.byKey(
          const ValueKey('cashier_menu_card_menu-1'),
        );
        await tester.scrollUntilVisible(
          coffeeCard,
          -120,
          scrollable: gridScrollable,
        );
        await tester.ensureVisible(coffeeCard);
        await tester.pumpAndSettle();
        await tester.tap(coffeeCard);
        await tester.pumpAndSettle();

        // Pick Large (23.000) + Extra Shot Espresso (+6.000) + increment qty to 2 => Rp 58.000.
        await tester.tap(find.byKey(const ValueKey('variant_option_var-1b')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('modifier_multi_opt-top-1')),
        );
        await tester.tap(
          find.byKey(const ValueKey('modifier_multi_opt-top-1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Tambah jumlah'));
        await tester.pumpAndSettle();

        expect(find.text('Tambah • Rp 58.000'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('menu_option_add_button')));
        await tester.pumpAndSettle();

        // Sticky bar now reflects 3 items and Rp 76.000 (18.000 + 58.000).
        expect(find.text('3 item'), findsOneWidget);
        expect(find.text('Rp 76.000'), findsOneWidget);

        // Tap summary opens CartPreviewSheet & allows clearing cart.
        await tester.tap(find.text('3 item'));
        await tester.pumpAndSettle();
        expect(find.text('Keranjang Pesanan'), findsOneWidget);
        expect(
          find.text('Large • Normal, Extra Shot Espresso'),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('cart_preview_clear_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kosongkan').last);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('cashier_sticky_cart_bar')),
          findsNothing,
        );
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'long-press opens QuickActionSheet for sold-out toggle and Add with Note',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

        // Tap sold-out Dimsum Ayam -> shows warning toast.
        final gridScrollable = find.descendant(
          of: find.byKey(const ValueKey('cashier_menu_grid')),
          matching: find.byType(Scrollable),
        );
        final dimsumCard = find.byKey(
          const ValueKey('cashier_menu_card_menu-5'),
        );
        await tester.scrollUntilVisible(
          dimsumCard,
          120,
          scrollable: gridScrollable,
        );
        await tester.ensureVisible(dimsumCard);
        await tester.pumpAndSettle();
        await tester.tap(dimsumCard);
        await tester.pump();
        expect(
          find.text(
            'Dimsum Ayam (4 Pcs) lagi habis nih. Tahan kartu buat aktifin lagi.',
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        // Long-press Dimsum -> Tandai Tersedia.
        await tester.longPress(dimsumCard);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('quick_action_toggle_availability')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Habis'), findsNothing);

        // Long-press Croissant Butter (plain item) -> Tambah dengan Catatan.
        final plainCard = find.byKey(
          const ValueKey('cashier_menu_card_menu-6'),
        );
        await tester.longPress(plainCard);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('quick_action_add_with_note')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('menu_option_note_field')),
          'Hangatkan sebentar',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('menu_option_add_button')));
        await tester.pumpAndSettle();

        expect(find.text('1 item'), findsOneWidget);
        await tester.tap(find.text('1 item'));
        await tester.pumpAndSettle();
        expect(find.text('Catatan: Hangatkan sebentar'), findsOneWidget);
      },
    );

    testWidgets(
      'empty catalog shows Tambah Menu Pertama CTA leading to MenuItemFormPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(
          _buildTestApp(source, catalogOverride: _EmptyCatalogNotifier.new),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum Ada Menu Nih'), findsOneWidget);
        await tester.tap(find.text('Tambah Menu Pertama'));
        await tester.pumpAndSettle();
        expect(find.byType(MenuItemFormPage), findsOneWidget);
      },
    );

    testWidgets(
      'renders 1-column horizontal cards on mobile and adaptive 2-column cards on tablet',
      (tester) async {
        final source = _seededSource();
        addTearDown(source.dispose);

        // Mobile portrait (390x844) -> 1 column stacked vertically.
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

        final mobileCard1 = tester.getRect(
          find.byKey(const ValueKey('cashier_menu_card_menu-1')),
        );
        final mobileCard2 = tester.getRect(
          find.byKey(const ValueKey('cashier_menu_card_menu-2')),
        );
        expect(mobileCard1.left, equals(mobileCard2.left));
        expect(mobileCard2.top, greaterThan(mobileCard1.bottom));
        expect(find.byType(Image), findsWidgets);

        final thumbRect = tester.getRect(
          find.descendant(
            of: find.byKey(const ValueKey('cashier_menu_card_menu-1')),
            matching: find.byType(Image),
          ),
        );
        final actionRect = tester.getRect(
          find.byKey(const ValueKey('cashier_card_action_menu-1')),
        );
        expect(actionRect.bottom, equals(thumbRect.bottom));

        // Tablet (800x1024) -> 2 columns side-by-side.
        tester.view.physicalSize = const Size(800, 1024);
        await tester.pumpAndSettle();

        final tabletCard1 = tester.getRect(
          find.byKey(const ValueKey('cashier_menu_card_menu-1')),
        );
        final tabletCard2 = tester.getRect(
          find.byKey(const ValueKey('cashier_menu_card_menu-2')),
        );
        expect(tabletCard1.top, equals(tabletCard2.top));
        expect(tabletCard2.left, greaterThan(tabletCard1.right));
      },
    );

    testWidgets(
      'displays virtual Paket chip when bundles exist, opens MenuOptionSheet with Isi Paket + Level Gula, and shows component snapshot in cart',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final source = _seededSource();
        addTearDown(source.dispose);

        await tester.pumpWidget(_buildTestApp(source));
        await tester.pumpAndSettle();

        final bundleChip = find.byKey(
          const ValueKey('cashier_category_chip_bundle'),
        );
        expect(bundleChip, findsOneWidget);

        await tester.tap(bundleChip);
        await tester.pumpAndSettle();

        expect(find.text('Paket Ngopi Santai'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('cashier_menu_card_menu-7')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Isi Paket'), findsOneWidget);
        expect(find.text('• Kopi Susu Gula Aren (Regular)'), findsOneWidget);
        expect(find.text('• Croissant Butter'), findsOneWidget);
        expect(find.text('Tambah • Rp 29.000'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('menu_option_add_button')));
        await tester.pumpAndSettle();

        expect(find.text('1 item'), findsOneWidget);
        await tester.tap(find.text('1 item'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Isi: Kopi Susu Gula Aren (Regular), Croissant Butter • Normal',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
