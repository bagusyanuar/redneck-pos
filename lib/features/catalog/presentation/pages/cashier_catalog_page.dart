import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/menu_item_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/store_hub_page.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/cashier_cart_mock_provider.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/cart_preview_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/cashier_app_bar.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/cashier_menu_card.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/cashier_quick_action_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_option_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_sticky_cart_bar.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Primary post-PIN Full-Focus Register screen displaying searchable category
/// chips, a responsive horizontal Cashier Menu list/grid (1 column on mobile,
/// adaptive 2–3 columns on tablets), variant/modifier selection, long-press
/// quick actions, and [RStickyCartBar].
class CashierCatalogPage extends ConsumerStatefulWidget {
  const CashierCatalogPage({super.key});

  @override
  ConsumerState<CashierCatalogPage> createState() => _CashierCatalogPageState();
}

class _CashierCatalogPageState extends ConsumerState<CashierCatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSettingsHub() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const StoreHubPage()));
  }

  void _openAddFirstMenu() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MenuItemFormPage()));
  }

  void _showOpenBillPlaceholder() {
    RToast.show(
      context,
      message: 'Fitur Open Bill lagi disiapin nih, bentar lagi hadir!',
      tone: RToastTone.info,
    );
  }

  void _showCheckoutPlaceholder() {
    RToast.show(
      context,
      message: 'Fitur Checkout & Pembayaran lagi disiapin nih!',
      tone: RToastTone.info,
    );
  }

  List<ModifierGroup> _attachedModifiers(
    MenuItem item,
    Map<String, ModifierGroup> groupMap,
  ) {
    final result = <ModifierGroup>[
      for (final id in item.modifierGroupIds)
        if (groupMap[id] != null) groupMap[id]!,
    ];
    result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }

  List<CartBundleComponent> _bundleComponentsFor(
    MenuItem item,
    CatalogMockState catalog,
  ) {
    if (!item.isBundle) return const [];
    return [
      for (final comp in catalog.resolveBundleComponents(item))
        if (comp.componentItem != null)
          CartBundleComponent(
            menuItemId: comp.componentItem!.id,
            menuName: comp.componentItem!.name,
            variantName: comp.componentVariant?.name,
            qty: comp.groupItem.qty,
          ),
    ];
  }

  Future<void> _openItemOptionSheet(
    MenuItem item,
    Map<String, ModifierGroup> groupMap,
    CatalogMockState catalog,
  ) async {
    final attachedGroups = _attachedModifiers(item, groupMap);
    final bundleComponents = _bundleComponentsFor(item, catalog);
    final result = await MenuOptionSheet.show(
      context: context,
      item: item,
      modifierGroups: attachedGroups,
      bundleComponents: bundleComponents,
    );
    if (result == null || !mounted) return;
    ref
        .read(cashierCartMockProvider.notifier)
        .addItem(
          item: item,
          variant: result.variant,
          modifiers: result.modifiers,
          bundleComponents: bundleComponents,
          note: result.note,
          quantity: result.quantity,
        );
  }

  Future<void> _handleItemTap(
    MenuItem item,
    Map<String, ModifierGroup> groupMap,
    CatalogMockState catalog,
  ) async {
    final effectiveAvailable = catalog.isEffectivelyAvailable(item);
    if (!effectiveAvailable) {
      final blockedBy = catalog.unavailabilityReason(item);
      RToast.show(
        context,
        message: blockedBy != null
            ? '${item.name} lagi habis karena $blockedBy kosong.'
            : '${item.name} lagi habis nih. Tahan kartu buat aktifin lagi.',
        tone: RToastTone.warning,
      );
      return;
    }

    if (!item.hasVariants && item.modifierGroupIds.isEmpty) {
      ref
          .read(cashierCartMockProvider.notifier)
          .addItem(
            item: item,
            bundleComponents: _bundleComponentsFor(item, catalog),
          );
      return;
    }

    await _openItemOptionSheet(item, groupMap, catalog);
  }

  Future<void> _handleItemLongPress(
    MenuItem item,
    Map<String, ModifierGroup> groupMap,
    CatalogMockState catalog,
  ) async {
    final action = await CashierQuickActionSheet.show(
      context: context,
      item: item,
    );
    if (action == null || !mounted) return;

    switch (action) {
      case CashierQuickAction.toggleAvailability:
        final next = !item.isAvailable;
        if (next && item.isBundle) {
          final simulated = item.copyWith(isAvailable: true);
          final blockedBy = catalog.unavailabilityReason(simulated);
          if (blockedBy != null) {
            RToast.show(
              context,
              message:
                  'Aktifin $blockedBy dulu ya biar paket ini bisa dijual lagi.',
              tone: RToastTone.warning,
            );
            return;
          }
        }
        ref
            .read(catalogMockProvider.notifier)
            .toggleMenuAvailability(item.id, next);
        RToast.show(
          context,
          message: next
              ? 'Sip, ${item.name} siap dijual lagi!'
              : 'Oke, ${item.name} ditandai habis dulu.',
          tone: next ? RToastTone.success : RToastTone.warning,
        );
      case CashierQuickAction.addWithNote:
        await _openItemOptionSheet(item, groupMap, catalog);
      case CashierQuickAction.editMenu:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => MenuItemFormPage(item: item)),
        );
    }
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategoryId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(
      activeLocalAccountProvider.select((async) => async.asData?.value),
    );
    final storeName = session?.tenant.storeName ?? 'Redneck POS';
    final outletLabel = session != null
        ? '${session.outlet.name} • ${session.device.deviceCode}'
        : 'Outlet Utama • K1';

    final catalog = ref.watch(catalogMockProvider);

    final activeCategories =
        catalog.categories.where((c) => c.isActive).toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final categoryMap = <String, MenuCategory>{
      for (final c in activeCategories) c.id: c,
    };
    final effectiveSelectedCategoryId =
        (_selectedCategoryId == CatalogMockState.bundleFilterId &&
                catalog.hasBundles) ||
            categoryMap.containsKey(_selectedCategoryId)
        ? _selectedCategoryId
        : null;

    final groupMap = <String, ModifierGroup>{
      for (final g in catalog.modifierGroups) g.id: g,
    };

    final normalizedQuery = _query.trim().toLowerCase();
    final filteredItems = catalog.items.where((item) {
      if (item.categoryId != null &&
          !categoryMap.containsKey(item.categoryId)) {
        return false;
      }
      if (effectiveSelectedCategoryId == CatalogMockState.bundleFilterId) {
        if (!item.isBundle) return false;
      } else if (effectiveSelectedCategoryId != null &&
          item.categoryId != effectiveSelectedCategoryId) {
        return false;
      }
      if (normalizedQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(normalizedQuery)) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final isCatalogEmpty = catalog.items.isEmpty;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: CashierAppBar(
        storeName: storeName,
        outletLabel: outletLabel,
        onOpenBillsTap: _showOpenBillPlaceholder,
        onSettingsTap: _openSettingsHub,
      ),
      body: SafeArea(
        bottom: isCatalogEmpty,
        child: isCatalogEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(PosTokens.screenPadding),
                  child: REmptyState(
                    icon: LucideIcons.utensils,
                    title: 'Belum Ada Menu Nih',
                    description: 'Yuk, tambahin menu andalanmu dulu biar langsung bisa jualan di kasir!',
                    actionLabel: 'Tambah Menu Pertama',
                    onAction: _openAddFirstMenu,
                  ),
                ),
              )
            : Stack(
                children: [
                  Column(
                    children: [
                      _CashierFilterHeader(
                        searchController: _searchController,
                        query: _query,
                        onQueryChanged: (value) =>
                            setState(() => _query = value),
                        onClearSearch: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        categories: activeCategories,
                        showBundleChip: catalog.hasBundles,
                        selectedCategoryId: effectiveSelectedCategoryId,
                        onCategorySelected: (id) =>
                            setState(() => _selectedCategoryId = id),
                      ),
                      Expanded(
                        child: filteredItems.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    PosTokens.screenPadding,
                                  ),
                                  child: REmptyState(
                                    icon: LucideIcons.searchX,
                                    title: 'Menu Nggak Ketemu Nih',
                                    description: 'Coba cek kata kunci atau pilih kategori lain ya.',
                                    actionLabel: 'Reset Filter',
                                    onAction: _resetFilters,
                                  ),
                                ),
                              )
                            : _CashierMenuGrid(
                                items: filteredItems,
                                catalog: catalog,
                                onItemTap: (item) =>
                                    _handleItemTap(item, groupMap, catalog),
                                onItemLongPress: (item) => _handleItemLongPress(
                                  item,
                                  groupMap,
                                  catalog,
                                ),
                              ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _CashierStickyCartSection(
                      onSummaryTap: () => CartPreviewSheet.show(
                        context: context,
                        onSaveBill: _showOpenBillPlaceholder,
                        onProceedCheckout: _showCheckoutPlaceholder,
                      ),
                      onPayTap: _showCheckoutPlaceholder,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CashierFilterHeader extends StatelessWidget {
  const _CashierFilterHeader({
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.onClearSearch,
    required this.categories,
    required this.showBundleChip,
    required this.selectedCategoryId,
    required this.onCategorySelected,
  });

  final TextEditingController searchController;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearSearch;
  final List<MenuCategory> categories;
  final bool showBundleChip;
  final String? selectedCategoryId;
  final ValueChanged<String?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PosTokens.screenPadding,
        12,
        PosTokens.screenPadding,
        6,
      ),
      child: Column(
        children: [
          RTextField(
            key: const ValueKey('cashier_search_field'),
            controller: searchController,
            hint: 'Cari menu apa nih?',
            size: RTextFieldSize.small,
            variant: RTextFieldVariant.outlined,
            prefixIcon: const Icon(LucideIcons.search),
            suffixIcon: query.isNotEmpty
                ? RFieldIconAction(
                    tooltip: 'Bersihkan pencarian',
                    onTap: onClearSearch,
                    icon: const Icon(LucideIcons.x, size: 16),
                  )
                : null,
            onChanged: onQueryChanged,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                RChip(
                  key: const ValueKey('cashier_category_chip_all'),
                  label: 'Semua',
                  size: RChipSize.compact,
                  variant: RChipVariant.solid,
                  selected: selectedCategoryId == null,
                  onTap: () => onCategorySelected(null),
                ),
                const SizedBox(width: 8),
                if (showBundleChip) ...[
                  RChip(
                    key: const ValueKey('cashier_category_chip_bundle'),
                    label: 'Paket',
                    size: RChipSize.compact,
                    variant: RChipVariant.solid,
                    selected:
                        selectedCategoryId == CatalogMockState.bundleFilterId,
                    onTap: () =>
                        onCategorySelected(CatalogMockState.bundleFilterId),
                  ),
                  const SizedBox(width: 8),
                ],
                for (final category in categories) ...[
                  RChip(
                    key: ValueKey('cashier_category_chip_${category.id}'),
                    label: category.name,
                    size: RChipSize.compact,
                    variant: RChipVariant.solid,
                    selected: selectedCategoryId == category.id,
                    onTap: () => onCategorySelected(category.id),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CashierMenuGrid extends ConsumerWidget {
  const _CashierMenuGrid({
    required this.items,
    required this.catalog,
    required this.onItemTap,
    required this.onItemLongPress,
  });

  final List<MenuItem> items;
  final CatalogMockState catalog;
  final ValueChanged<MenuItem> onItemTap;
  final ValueChanged<MenuItem> onItemLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.4);
    final cardExtent = 108.0 + ((textScale - 1.0) * 44.0);
    final hasCartItems = ref.watch(
      cashierCartMockProvider.select((cart) => cart.totalItemCount > 0),
    );
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = bottomSafe + (hasCartItems ? 96.0 : 20.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 960
            ? 3
            : (constraints.maxWidth >= 600 ? 2 : 1);

        return GridView.builder(
          key: const ValueKey('cashier_menu_grid'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            PosTokens.screenPadding,
            8,
            PosTokens.screenPadding,
            bottomPadding,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 10,
            crossAxisSpacing: 12,
            mainAxisExtent: cardExtent,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return RepaintBoundary(
              child: Consumer(
                builder: (context, ref, _) {
                  final cartQty = ref.watch(
                    cashierCartMockProvider.select(
                      (cart) => cart.quantityForMenuItem(item.id),
                    ),
                  );
                  String? bundleSubtitle;
                  if (item.isBundle) {
                    final summary = catalog.formatBundleSummary(item);
                    bundleSubtitle = item.modifierGroupIds.isNotEmpty
                        ? '$summary • Add-on'
                        : summary;
                  }
                  return CashierMenuCard(
                    item: item,
                    cartQuantity: cartQty,
                    isAvailableOverride: catalog.isEffectivelyAvailable(item),
                    subtitleOverride: bundleSubtitle,
                    onTap: () => onItemTap(item),
                    onLongPress: () => onItemLongPress(item),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _CashierStickyCartSection extends ConsumerWidget {
  const _CashierStickyCartSection({
    required this.onSummaryTap,
    required this.onPayTap,
  });

  final VoidCallback onSummaryTap;
  final VoidCallback onPayTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(
      cashierCartMockProvider.select(
        (cart) =>
            (itemCount: cart.totalItemCount, totalAmount: cart.subtotalAmount),
      ),
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: summary.itemCount == 0
          ? const SizedBox.shrink()
          : RStickyCartBar(
              key: const ValueKey('cashier_sticky_cart_bar'),
              itemCount: summary.itemCount,
              totalAmount: summary.totalAmount,
              onSummaryTap: onSummaryTap,
              onPrimaryPressed: onPayTap,
            ),
    );
  }
}
