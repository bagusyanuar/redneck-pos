import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/catalog_management_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/menu_item_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/modifier_group_form_page.dart';

Widget _buildTestApp() {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.light,
      home: const CatalogManagementPage(),
    ),
  );
}

void main() {
  group('CatalogManagementPage mock slice', () {
    testWidgets(
      'supports tab switching, search, availability toggle, and adding menu with variants',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Seeded mock items appear on Menu tab with clean 1-line subtitle and min-max price.
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);
        expect(find.text('Kopi • 2 varian • 2 add-on'), findsOneWidget);
        expect(find.text('Rp 18.000 – 23.000'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('manage_menu_card_menu-1')),
            matching: find.text('Habis'),
          ),
          findsNothing,
        );
        expect(find.text('Nasi Goreng Kampung'), findsOneWidget);

        // Search field and status filter button align in height both before and during search.
        final initialSearchHeight = tester
            .getSize(find.byKey(const ValueKey('catalog_menu_search_field')))
            .height;
        final initialFilterHeight = tester
            .getSize(
              find.byKey(const ValueKey('catalog_menu_status_filter_button')),
            )
            .height;
        expect(initialSearchHeight, initialFilterHeight);

        // Filter via search.
        await tester.enterText(
          find.byKey(const ValueKey('catalog_menu_search_field')),
          'Matcha',
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .getSize(find.byKey(const ValueKey('catalog_menu_search_field')))
              .height,
          initialSearchHeight,
        );
        expect(
          tester
              .getSize(
                find.byKey(const ValueKey('catalog_menu_status_filter_button')),
              )
              .height,
          initialSearchHeight,
        );
        expect(find.text('Matcha Latte'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsNothing);

        // Clear search.
        await tester.enterText(
          find.byKey(const ValueKey('catalog_menu_search_field')),
          '',
        );
        await tester.pumpAndSettle();

        // Toggle availability on Matcha Latte.
        await tester.tap(
          find.byKey(const ValueKey('manage_menu_switch_menu-3')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('manage_menu_card_menu-3')),
            matching: find.text('Habis'),
          ),
          findsOneWidget,
        );
        expect(
          find.text('Oke, Matcha Latte ditandai habis dulu.'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        // Open compact status filter sheet and filter "Yang Lagi Habis".
        await tester.tap(
          find.byKey(const ValueKey('catalog_menu_status_filter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yang Lagi Habis'));
        await tester.pumpAndSettle();
        expect(find.text('Matcha Latte'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren'), findsNothing);

        // Reset filter back to Semua Status.
        await tester.tap(
          find.byKey(const ValueKey('catalog_menu_status_filter_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Semua Status'));
        await tester.pumpAndSettle();
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);

        // Open MenuItemFormPage via primary CTA.
        await tester.tap(
          find.byKey(const ValueKey('catalog_management_primary_cta')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MenuItemFormPage), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('menu_form_name_field')),
          'Es Teh Leci',
        );

        // Toggle variants on: base price field hides and preset chips appear.
        await tester.ensureVisible(
          find.byKey(const ValueKey('menu_form_has_variants_switch')),
        );
        await tester.tap(
          find.byKey(const ValueKey('menu_form_has_variants_switch')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('menu_form_base_price_field')),
          findsNothing,
        );

        await tester.ensureVisible(find.text('+ Hot / Ice'));
        await tester.tap(find.text('+ Hot / Ice'));
        await tester.pumpAndSettle();
        expect(find.text('Sip, varian Hot & Ice ditambahin!'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Hot / Ice'));
        await tester.pumpAndSettle();
        expect(
          find.text('Varian Hot & Ice udah ada di daftar kok.'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        await tester.ensureVisible(
          find.byKey(const ValueKey('variant_price_field_0')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('variant_price_field_0')),
          '12000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('variant_price_field_1')),
          '15000',
        );
        await tester.pumpAndSettle();
        final price0Editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('variant_price_field_0')),
            matching: find.byType(EditableText),
          ),
        );
        final price1Editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('variant_price_field_1')),
            matching: find.byType(EditableText),
          ),
        );
        expect(price0Editable.controller.text, '12.000');
        expect(price1Editable.controller.text, '15.000');

        await tester.tap(find.byKey(const ValueKey('menu_form_save_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        // Newly added menu appears in the management list with formatted range.
        final verticalListScrollable = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          find.text('Es Teh Leci'),
          300,
          scrollable: verticalListScrollable.last,
        );
        expect(find.text('Es Teh Leci'), findsOneWidget);
        expect(find.text('Rp 12.000 – 15.000'), findsOneWidget);
      },
    );

    testWidgets('supports Category and Master Add-On tabs with creation flows', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Switch to Category tab via swipe on TabBarView.
      await tester.fling(find.byType(TabBarView), const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Kopi'), findsOneWidget);
      expect(find.byTooltip('Tambah Kategori'), findsOneWidget);

      // Add a new category via bottom sheet.
      await tester.tap(
        find.byKey(const ValueKey('catalog_management_primary_cta')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category_name_field')),
        'Dessert',
      );
      await tester.tap(find.byKey(const ValueKey('category_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Dessert'), findsOneWidget);
      expect(find.text('Belum ada menu'), findsOneWidget);

      // Switch to Add-On tab.
      await tester.tap(find.text('Add-On'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('modifier_bulk_toggle_banner')),
        findsOneWidget,
      );
      expect(find.text('Bahan lagi habis?'), findsOneWidget);
      expect(find.text('Level Gula'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('manage_modifier_card_mod-sugar')),
          matching: find.text('Wajib pilih 1'),
        ),
        findsOneWidget,
      );
      expect(find.text('Ekstra Topping'), findsOneWidget);
      expect(find.byTooltip('Tambah Add-On'), findsOneWidget);

      // Toggle an option badge directly from the Add-On card.
      await tester.tap(find.text('Less Sugar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Oke, opsi "Less Sugar" ditandai habis dulu.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));

      // Open ModifierGroupFormPage and create a new Master Add-On group.
      await tester.tap(
        find.byKey(const ValueKey('catalog_management_primary_cta')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ModifierGroupFormPage), findsOneWidget);
      expect(find.text('Maksimal Boleh Pilih'), findsOneWidget);

      // Toggle selection mode cards and verify max selections hides on Pilih 1.
      await tester.tap(find.byKey(const ValueKey('modifier_mode_single')));
      await tester.pumpAndSettle();
      expect(find.text('Maksimal Boleh Pilih'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('modifier_mode_multiple')));
      await tester.pumpAndSettle();
      expect(find.text('Maksimal Boleh Pilih'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('modifier_group_name_field')),
        'Saus Pilihan',
      );
      await tester.enterText(
        find.byKey(const ValueKey('option_name_field_0')),
        'Saus Keju',
      );
      await tester.enterText(
        find.byKey(const ValueKey('option_price_field_0')),
        '3000',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('option_price_field_0')),
          matching: find.text('3.000'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('modifier_add_option_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('modifier_add_option_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('DAFTAR PILIHAN (2)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('option_name_field_1')),
        'Saus Sambal',
      );
      await tester.tap(
        find.byKey(const ValueKey('modifier_group_save_button')),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      final verticalListScrollable = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      await tester.scrollUntilVisible(
        find.text('Saus Pilihan'),
        300,
        scrollable: verticalListScrollable.last,
      );
      expect(find.text('Saus Pilihan'), findsOneWidget);
      expect(find.text('Belum dipakai'), findsOneWidget);
    });

    testWidgets(
      'supports drag-and-drop category reordering and syncs Menu filter chip order',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Switch to Category tab.
        await tester.tap(find.text('Kategori'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('category_reorder_hint')),
          findsOneWidget,
        );
        expect(find.text('Mau atur urutan kategori?'), findsOneWidget);

        final coffeeHandle = find.byKey(
          const ValueKey('category_drag_handle_cat-coffee'),
        );
        final snackHandle = find.byKey(
          const ValueKey('category_drag_handle_cat-snack'),
        );
        expect(coffeeHandle, findsOneWidget);
        expect(snackHandle, findsOneWidget);

        // Drag Snack above Kopi using the dedicated drag handle (including a brief hold
        // before moving to ensure no Tooltip gesture steals the drag).
        final start = tester.getCenter(snackHandle) + const Offset(12, 0);
        final target = tester.getCenter(coffeeHandle);
        final totalDy = target.dy - start.dy - 24;
        final gesture = await tester.startGesture(start);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Geser untuk urutkan'), findsNothing);
        const steps = 10;
        for (var i = 1; i <= steps; i++) {
          await gesture.moveTo(
            Offset(start.dx, start.dy + (totalDy * i / steps)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        // Hint auto-hides after the user successfully reorders once.
        expect(
          find.byKey(const ValueKey('category_reorder_hint')),
          findsNothing,
        );

        // Snack card is now positioned above Kopi card.
        final snackTop = tester
            .getTopLeft(
              find.byKey(const ValueKey('manage_category_card_cat-snack')),
            )
            .dy;
        final coffeeTop = tester
            .getTopLeft(
              find.byKey(const ValueKey('manage_category_card_cat-coffee')),
            )
            .dy;
        expect(snackTop, lessThan(coffeeTop));

        // Tapping a category card still opens the edit sheet cleanly.
        await tester.tap(
          find.byKey(const ValueKey('manage_category_card_cat-snack')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Edit Kategori'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('category_save_button')));
        await tester.pumpAndSettle();

        // Switch back to Menu tab and verify filter chips match new order.
        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();

        final snackChipX = tester.getTopLeft(find.text('Snack').first).dx;
        final coffeeChipX = tester.getTopLeft(find.text('Kopi').first).dx;
        expect(snackChipX, lessThan(coffeeChipX));
      },
    );

    testWidgets(
      'adapts header primary pill label cleanly on narrow screens without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final ctaFinder = find.byKey(
          const ValueKey('catalog_management_primary_cta'),
        );
        expect(
          find.descendant(of: ctaFinder, matching: find.text('Menu')),
          findsOneWidget,
        );

        await tester.tap(find.text('Kategori').first);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: ctaFinder, matching: find.text('Kategori')),
          findsOneWidget,
        );

        await tester.tap(find.text('Add-On').first);
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: ctaFinder, matching: find.text('Add-On')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('allows manually dismissing category reorder hint banner', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kategori'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('category_reorder_hint')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('category_reorder_hint_dismiss')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('category_reorder_hint')), findsNothing);
    });

    testWidgets(
      'places category delete action in sheet header and deletes empty category',
      (tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Kategori'));
        await tester.pumpAndSettle();

        // Create an empty category so it can be deleted cleanly.
        await tester.tap(
          find.byKey(const ValueKey('catalog_management_primary_cta')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('category_name_field')),
          'Dessert',
        );
        await tester.tap(find.byKey(const ValueKey('category_save_button')));
        await tester.pumpAndSettle();
        expect(find.text('Dessert'), findsOneWidget);

        // Open edit sheet and delete via header icon action.
        await tester.tap(find.text('Dessert'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('category_delete_button')));
        await tester.pumpAndSettle();
        expect(find.text('Hapus Kategori Ini?'), findsOneWidget);

        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        expect(find.text('Dessert'), findsNothing);
      },
    );

    testWidgets(
      'long-press on manage menu card opens 4 quick actions and supports duplicate, toggle, and delete',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Long-press Kopi Susu Gula Aren card to open Aksi Cepat sheet.
        await tester.longPress(
          find.byKey(const ValueKey('manage_menu_card_menu-1')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aksi Cepat'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('manage_quick_action_toggle_availability')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('manage_quick_action_duplicate')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('manage_quick_action_edit')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('manage_quick_action_delete')),
          findsOneWidget,
        );

        // Toggle availability from quick action sheet.
        await tester.tap(
          find.byKey(const ValueKey('manage_quick_action_toggle_availability')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('manage_menu_card_menu-1')),
            matching: find.text('Habis'),
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        // Long-press again -> Duplikat Menu opens pre-filled form as new menu.
        await tester.longPress(
          find.byKey(const ValueKey('manage_menu_card_menu-1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('manage_quick_action_duplicate')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MenuItemFormPage), findsOneWidget);
        expect(find.text('Duplikat Menu'), findsOneWidget);
        expect(find.text('Kopi Susu Gula Aren (Salinan)'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('menu_form_name_field')),
          'Kopi Susu Caramel',
        );
        await tester.tap(find.byKey(const ValueKey('menu_form_save_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        // Original and duplicated menu both exist.
        expect(find.text('Kopi Susu Gula Aren'), findsOneWidget);
        final verticalListScrollable = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          find.text('Kopi Susu Caramel'),
          300,
          scrollable: verticalListScrollable.last,
        );
        expect(find.text('Kopi Susu Caramel'), findsOneWidget);

        // Long-press Americano (menu-2) -> Hapus Menu -> confirm delete.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('manage_menu_card_menu-2')),
          -300,
          scrollable: verticalListScrollable.last,
        );
        await tester.longPress(
          find.byKey(const ValueKey('manage_menu_card_menu-2')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('manage_quick_action_delete')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hapus Menu Ini?'), findsOneWidget);
        await tester.tap(find.text('Hapus Menu'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        expect(find.text('Americano'), findsNothing);
      },
    );

    testWidgets(
      'supports creating a Menu Paket via segmented toggle, component variant picker, and margin helper',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Virtual Paket chip is visible and filters to seeded Paket Ngopi Santai.
        final bundleChip = find.byKey(
          const ValueKey('catalog_menu_chip_bundle'),
        );
        expect(bundleChip, findsOneWidget);
        await tester.tap(bundleChip);
        await tester.pumpAndSettle();
        expect(find.text('Paket Ngopi Santai'), findsOneWidget);

        // Open MenuItemFormPage and switch to Menu Paket.
        await tester.tap(
          find.byKey(const ValueKey('catalog_management_primary_cta')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Menu Paket'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('menu_form_category_field')),
          findsNothing,
        );

        await tester.enterText(
          find.byKey(const ValueKey('menu_form_name_field')),
          'Paket Pagi Mantap',
        );

        // Add component with variants (Kopi Susu Gula Aren -> Large 23.000).
        await tester.ensureVisible(
          find.byKey(const ValueKey('bundle_add_component_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('bundle_add_component_button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('bundle_pick_item_menu-1')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('bundle_pick_variant_var-1b')),
        );
        await tester.pumpAndSettle();

        // Add plain component (Croissant Butter 18.000).
        await tester.ensureVisible(
          find.byKey(const ValueKey('bundle_add_component_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('bundle_add_component_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('bundle_pick_item_menu-6')));
        await tester.pumpAndSettle();

        // Enter bundle price 30.000 and verify margin helper (normal 41.000, hemat 11.000 / 27%).
        await tester.ensureVisible(
          find.byKey(const ValueKey('menu_form_bundle_price_field')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('menu_form_bundle_price_field')),
          '30000',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Total harga satuan: Rp 41.000 • Hemat Rp 11.000 (27%)'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('menu_form_save_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        // Filter via virtual Paket chip and confirm new bundle appears.
        await tester.tap(
          find.byKey(const ValueKey('catalog_menu_chip_bundle')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Paket Ngopi Santai'), findsOneWidget);
        expect(find.text('Paket Pagi Mantap'), findsOneWidget);
      },
    );

    testWidgets(
      'generates 2D variant combinations preserving existing dimension prices',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('catalog_management_primary_cta')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('menu_form_name_field')),
          'Coklat Klasik',
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey('menu_form_has_variants_switch')),
        );
        await tester.tap(
          find.byKey(const ValueKey('menu_form_has_variants_switch')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('+ Regular / Large'));
        await tester.tap(find.text('+ Regular / Large'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('variant_price_field_0')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('variant_price_field_0')),
          '15000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('variant_price_field_1')),
          '20000',
        );

        // Open Kombinasi 2D sheet: Dimension 1 pre-fills 'Regular, Large'.
        await tester.ensureVisible(
          find.byKey(const ValueKey('variant_combination_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey('variant_combination_button')),
        );
        await tester.pumpAndSettle();

        final dim1Editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('combo_dim1_field')),
            matching: find.byType(EditableText),
          ),
        );
        expect(dim1Editable.controller.text, 'Regular, Large');

        await tester.tap(find.text('Hot, Ice'));
        await tester.pumpAndSettle();

        expect(find.text('Preview (4 kombinasi)'), findsOneWidget);
        expect(find.text('Regular • Hot'), findsOneWidget);
        expect(find.text('Large • Ice'), findsOneWidget);

        // Add a 3rd dynamic choice group (2 x 2 x 2 = 8), then remove it back to 4.
        await tester.ensureVisible(
          find.byKey(const ValueKey('combo_add_group_button')),
        );
        await tester.tap(find.byKey(const ValueKey('combo_add_group_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('combo_dim3_field')),
          'Original, Oat',
        );
        await tester.pumpAndSettle();
        expect(find.text('Preview (8 kombinasi)'), findsOneWidget);
        expect(find.text('Regular • Hot • Oat'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('combo_remove_group_2')));
        await tester.pumpAndSettle();
        expect(find.text('Preview (4 kombinasi)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('combo_apply_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        // Seeded prices preserved per dimension 1 and all 4 rows saved cleanly.
        final combo0Price = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('variant_price_field_0')),
            matching: find.byType(EditableText),
          ),
        );
        final combo2Price = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('variant_price_field_2')),
            matching: find.byType(EditableText),
          ),
        );
        expect(combo0Price.controller.text, '15.000');
        expect(combo2Price.controller.text, '20.000');
        expect(find.text('Pilihan Awal'), findsOneWidget);
        expect(find.text('Pilih Duluan'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('menu_form_save_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));

        final verticalListScrollable = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          find.text('Coklat Klasik'),
          300,
          scrollable: verticalListScrollable.last,
        );
        expect(find.text('Coklat Klasik'), findsOneWidget);
        expect(find.text('Kopi • 4 varian'), findsOneWidget);
      },
    );
  });
}
