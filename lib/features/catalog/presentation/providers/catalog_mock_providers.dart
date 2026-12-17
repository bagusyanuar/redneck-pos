import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:redneck_pos/features/catalog/domain/entities/bundle_group.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';

const _uuid = Uuid();

/// Resolved view of a [BundleGroupItem] paired with its live catalog [MenuItem]
/// and optional locked [MenuVariant].
class ResolvedBundleComponent {
  const ResolvedBundleComponent({
    required this.groupItem,
    required this.componentItem,
    required this.componentVariant,
    required this.unitNormalPrice,
    required this.isAvailable,
  });

  final BundleGroupItem groupItem;
  final MenuItem? componentItem;
  final MenuVariant? componentVariant;
  final int unitNormalPrice;
  final bool isAvailable;

  String get displayName {
    final item = componentItem;
    if (item == null) return 'Menu terhapus';
    final variant = componentVariant;
    if (variant != null) return '${item.name} (${variant.name})';
    return item.name;
  }
}

/// Ephemeral in-memory catalog state for UI slicing before Drift persistence
/// is wired in the next implementation step.
class CatalogMockState {
  const CatalogMockState({
    required this.categories,
    required this.items,
    required this.modifierGroups,
    this.showCategoryReorderHint = true,
  });

  /// Sentinel filter token representing the virtual `Paket` chip.
  static const String bundleFilterId = '__bundle__';

  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final List<ModifierGroup> modifierGroups;
  final bool showCategoryReorderHint;

  bool get hasBundles => items.any((item) => item.isBundle);

  MenuCategory? categoryById(String id) {
    for (final cat in categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  MenuItem? itemById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  ModifierGroup? modifierGroupById(String id) {
    for (final group in modifierGroups) {
      if (group.id == id) return group;
    }
    return null;
  }

  int itemCountForCategory(String categoryId) {
    var count = 0;
    for (final item in items) {
      if (item.categoryId == categoryId) count++;
    }
    return count;
  }

  int itemCountForModifierGroup(String groupId) {
    var count = 0;
    for (final item in items) {
      if (item.modifierGroupIds.contains(groupId)) count++;
    }
    return count;
  }

  /// Resolves every component inside [bundle] against live catalog items/variants.
  List<ResolvedBundleComponent> resolveBundleComponents(MenuItem bundle) {
    if (!bundle.isBundle) return const [];
    final result = <ResolvedBundleComponent>[];
    for (final groupItem in bundle.bundleItems) {
      final comp = itemById(groupItem.componentMenuId);
      if (comp == null || comp.isBundle) {
        result.add(
          ResolvedBundleComponent(
            groupItem: groupItem,
            componentItem: null,
            componentVariant: null,
            unitNormalPrice: 0,
            isAvailable: false,
          ),
        );
        continue;
      }
      MenuVariant? lockedVariant;
      if (groupItem.componentVariantId != null) {
        for (final v in comp.variants) {
          if (v.id == groupItem.componentVariantId) {
            lockedVariant = v;
            break;
          }
        }
      }
      final variantValid =
          groupItem.componentVariantId == null || lockedVariant != null;
      final available =
          comp.isAvailable &&
          variantValid &&
          (lockedVariant?.isAvailable ?? true);
      final unitNormalPrice = lockedVariant?.price ?? comp.basePrice;
      result.add(
        ResolvedBundleComponent(
          groupItem: groupItem,
          componentItem: comp,
          componentVariant: lockedVariant,
          unitNormalPrice: unitNormalPrice,
          isAvailable: available,
        ),
      );
    }
    return result;
  }

  /// Effective availability considering bundle component & variant status.
  bool isEffectivelyAvailable(MenuItem item) {
    if (!item.isAvailable) return false;
    if (!item.isBundle) return true;
    final components = resolveBundleComponents(item);
    if (components.isEmpty) return false;
    return components.every((c) => c.isAvailable);
  }

  /// Returns the first unavailable component name when a bundle is blocked by
  /// an unavailable component (even though the bundle toggle itself is true).
  String? unavailabilityReason(MenuItem item) {
    if (!item.isBundle || !item.isAvailable) return null;
    for (final comp in resolveBundleComponents(item)) {
      if (!comp.isAvailable) return comp.displayName;
    }
    return null;
  }

  int normalPriceForBundle(MenuItem bundle) {
    var total = 0;
    for (final comp in resolveBundleComponents(bundle)) {
      total += comp.unitNormalPrice * comp.groupItem.qty;
    }
    return total;
  }

  /// Concise 1-line summary of a bundle's components for list cards.
  String formatBundleSummary(MenuItem bundle) {
    final resolved = resolveBundleComponents(bundle);
    if (resolved.isEmpty) return 'Paket';
    if (resolved.length <= 2) {
      final labels = resolved.map((c) {
        final name = c.componentItem?.name ?? 'Menu';
        return c.groupItem.qty > 1 ? '${c.groupItem.qty}x $name' : name;
      });
      return 'Paket • ${labels.join(' + ')}';
    }
    return 'Paket • ${resolved.length} item';
  }

  List<MenuItem> bundlesUsingMenuItem(String menuItemId) {
    return [
      for (final item in items)
        if (item.isBundle &&
            item.bundleItems.any((b) => b.componentMenuId == menuItemId))
          item,
    ];
  }

  List<MenuItem> bundlesUsingVariant(String variantId) {
    return [
      for (final item in items)
        if (item.isBundle &&
            item.bundleItems.any((b) => b.componentVariantId == variantId))
          item,
    ];
  }

  /// Distinct variant names already used in this store for fast one-tap suggestions.
  List<String> get distinctVariantNames {
    final seen = <String>{};
    final result = <String>[];
    for (final item in items) {
      for (final variant in item.variants) {
        final trimmed = variant.name.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
          result.add(trimmed);
        }
      }
    }
    return result;
  }

  CatalogMockState copyWith({
    List<MenuCategory>? categories,
    List<MenuItem>? items,
    List<ModifierGroup>? modifierGroups,
    bool? showCategoryReorderHint,
  }) {
    return CatalogMockState(
      categories: categories ?? this.categories,
      items: items ?? this.items,
      modifierGroups: modifierGroups ?? this.modifierGroups,
      showCategoryReorderHint:
          showCategoryReorderHint ?? this.showCategoryReorderHint,
    );
  }
}

/// Interactive mock state controller for Menu, Category, and Master Add-On management.
class CatalogMockNotifier extends Notifier<CatalogMockState> {
  @override
  CatalogMockState build() => _seededState();

  static CatalogMockState _seededState() {
    const categories = [
      MenuCategory(id: 'cat-coffee', name: 'Kopi', sortOrder: 0),
      MenuCategory(id: 'cat-non-coffee', name: 'Non-Kopi', sortOrder: 1),
      MenuCategory(id: 'cat-food', name: 'Makanan', sortOrder: 2),
      MenuCategory(id: 'cat-snack', name: 'Snack', sortOrder: 3),
    ];

    const modifierGroups = [
      ModifierGroup(
        id: 'mod-sugar',
        name: 'Level Gula',
        selectionMode: ModifierSelectionMode.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        sortOrder: 0,
        options: [
          ModifierOption(id: 'opt-sugar-1', name: 'Normal', sortOrder: 0),
          ModifierOption(id: 'opt-sugar-2', name: 'Less Sugar', sortOrder: 1),
          ModifierOption(id: 'opt-sugar-3', name: 'No Sugar', sortOrder: 2),
        ],
      ),
      ModifierGroup(
        id: 'mod-topping',
        name: 'Ekstra Topping',
        selectionMode: ModifierSelectionMode.multiple,
        isRequired: false,
        minSelections: 0,
        maxSelections: 3,
        sortOrder: 1,
        options: [
          ModifierOption(
            id: 'opt-top-1',
            name: 'Extra Shot Espresso',
            priceDelta: 6000,
            sortOrder: 0,
          ),
          ModifierOption(
            id: 'opt-top-2',
            name: 'Oat Milk',
            priceDelta: 7000,
            sortOrder: 1,
          ),
          ModifierOption(
            id: 'opt-top-3',
            name: 'Boba Brown Sugar',
            priceDelta: 5000,
            isAvailable: false,
            sortOrder: 2,
          ),
        ],
      ),
      ModifierGroup(
        id: 'mod-spice',
        name: 'Level Pedas',
        selectionMode: ModifierSelectionMode.single,
        isRequired: true,
        minSelections: 1,
        maxSelections: 1,
        sortOrder: 2,
        options: [
          ModifierOption(id: 'opt-spice-1', name: 'Tidak Pedas', sortOrder: 0),
          ModifierOption(id: 'opt-spice-2', name: 'Sedang', sortOrder: 1),
          ModifierOption(id: 'opt-spice-3', name: 'Ekstra Pedas', sortOrder: 2),
        ],
      ),
    ];

    const items = [
      MenuItem(
        id: 'menu-1',
        categoryId: 'cat-coffee',
        name: 'Kopi Susu Gula Aren',
        description: 'Espresso house blend dengan susu segar dan gula aren.',
        basePrice: 18000,
        hasMockPhoto: true,
        monogramTone: MenuMonogramTone.terracotta,
        sortOrder: 0,
        variants: [
          MenuVariant(
            id: 'var-1a',
            name: 'Regular',
            price: 18000,
            isDefault: true,
            sortOrder: 0,
          ),
          MenuVariant(id: 'var-1b', name: 'Large', price: 23000, sortOrder: 1),
        ],
        modifierGroupIds: ['mod-sugar', 'mod-topping'],
      ),
      MenuItem(
        id: 'menu-2',
        categoryId: 'cat-coffee',
        name: 'Americano',
        basePrice: 15000,
        monogramTone: MenuMonogramTone.espresso,
        sortOrder: 1,
        variants: [
          MenuVariant(
            id: 'var-2a',
            name: 'Hot',
            price: 15000,
            isDefault: true,
            sortOrder: 0,
          ),
          MenuVariant(id: 'var-2b', name: 'Ice', price: 17000, sortOrder: 1),
        ],
        modifierGroupIds: ['mod-sugar'],
      ),
      MenuItem(
        id: 'menu-3',
        categoryId: 'cat-non-coffee',
        name: 'Matcha Latte',
        description: 'Pure Uji matcha creamy tanpa pemanis tambahan.',
        basePrice: 22000,
        monogramTone: MenuMonogramTone.emerald,
        sortOrder: 2,
        variants: [
          MenuVariant(
            id: 'var-3a',
            name: 'Hot',
            price: 22000,
            isDefault: true,
            sortOrder: 0,
          ),
          MenuVariant(id: 'var-3b', name: 'Ice', price: 25000, sortOrder: 1),
        ],
        modifierGroupIds: ['mod-sugar', 'mod-topping'],
      ),
      MenuItem(
        id: 'menu-4',
        categoryId: 'cat-food',
        name: 'Nasi Goreng Kampung',
        description: 'Disajikan dengan telur mata sapi, acar, dan kerupuk.',
        basePrice: 24000,
        hasMockPhoto: true,
        monogramTone: MenuMonogramTone.amber,
        sortOrder: 3,
        variants: [
          MenuVariant(
            id: 'var-4a',
            name: 'Biasa',
            price: 24000,
            isDefault: true,
            sortOrder: 0,
          ),
          MenuVariant(id: 'var-4b', name: 'Jumbo', price: 32000, sortOrder: 1),
        ],
        modifierGroupIds: ['mod-spice'],
      ),
      MenuItem(
        id: 'menu-5',
        categoryId: 'cat-snack',
        name: 'Dimsum Ayam (4 Pcs)',
        basePrice: 16000,
        monogramTone: MenuMonogramTone.teal,
        isAvailable: false,
        sortOrder: 4,
        modifierGroupIds: ['mod-spice'],
      ),
      MenuItem(
        id: 'menu-6',
        categoryId: 'cat-snack',
        name: 'Croissant Butter',
        basePrice: 18000,
        monogramTone: MenuMonogramTone.cobalt,
        sortOrder: 5,
      ),
      MenuItem(
        id: 'menu-7',
        itemType: MenuItemType.bundle,
        name: 'Paket Ngopi Santai',
        description: 'Kopi Susu Gula Aren (Regular) + Croissant Butter.',
        basePrice: 29000,
        monogramTone: MenuMonogramTone.terracotta,
        sortOrder: 6,
        modifierGroupIds: ['mod-sugar'],
        bundleGroups: [
          BundleGroup(
            id: 'bg-1',
            name: 'Isi Paket',
            selectionMode: BundleSelectionMode.fixed,
            items: [
              BundleGroupItem(
                id: 'bgi-1',
                componentMenuId: 'menu-1',
                componentVariantId: 'var-1a',
                qty: 1,
                sortOrder: 0,
              ),
              BundleGroupItem(
                id: 'bgi-2',
                componentMenuId: 'menu-6',
                qty: 1,
                sortOrder: 1,
              ),
            ],
          ),
        ],
      ),
    ];

    return const CatalogMockState(
      categories: categories,
      items: items,
      modifierGroups: modifierGroups,
    );
  }

  // ---------------------------------------------------------------------------
  // Menu Item Actions
  // ---------------------------------------------------------------------------

  void toggleMenuAvailability(String itemId, bool isAvailable) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == itemId)
            item.copyWith(isAvailable: isAvailable)
          else
            item,
      ],
    );
  }

  void saveMenuItem(MenuItem item) {
    final exists = state.items.any((existing) => existing.id == item.id);
    if (exists) {
      state = state.copyWith(
        items: [
          for (final existing in state.items)
            if (existing.id == item.id) item else existing,
        ],
      );
    } else {
      final newItem = item.copyWith(
        id: item.id.isEmpty ? _uuid.v4() : item.id,
        sortOrder: state.items.length,
      );
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  bool deleteMenuItem(String itemId) {
    if (state.bundlesUsingMenuItem(itemId).isNotEmpty) {
      return false;
    }
    state = state.copyWith(
      items: state.items.where((item) => item.id != itemId).toList(),
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // Category Actions
  // ---------------------------------------------------------------------------

  MenuCategory saveCategory({
    String? id,
    required String name,
    bool isActive = true,
  }) {
    final trimmed = name.trim();
    if (id != null && state.categories.any((c) => c.id == id)) {
      late MenuCategory updated;
      state = state.copyWith(
        categories: [
          for (final cat in state.categories)
            if (cat.id == id)
              (updated = cat.copyWith(name: trimmed, isActive: isActive))
            else
              cat,
        ],
      );
      return updated;
    }

    final nextSortOrder = state.categories.isEmpty
        ? 0
        : state.categories
                  .map((c) => c.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;
    final created = MenuCategory(
      id: _uuid.v4(),
      name: trimmed,
      sortOrder: nextSortOrder,
      isActive: isActive,
    );
    state = state.copyWith(categories: [...state.categories, created]);
    return created;
  }

  void toggleCategoryActive(String categoryId, bool isActive) {
    state = state.copyWith(
      categories: [
        for (final cat in state.categories)
          if (cat.id == categoryId) cat.copyWith(isActive: isActive) else cat,
      ],
    );
  }

  /// Reorders categories from [oldIndex] to [newIndex] (already adjusted for
  /// removal, matching `ReorderableListView.onReorderItem`).
  void reorderCategory(int oldIndex, int newIndex) {
    final sorted = [...state.categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (oldIndex < 0 || oldIndex >= sorted.length) return;
    if (newIndex < 0 || newIndex >= sorted.length) return;
    if (oldIndex == newIndex) return;

    final moved = sorted.removeAt(oldIndex);
    sorted.insert(newIndex, moved);

    state = state.copyWith(
      categories: [
        for (var i = 0; i < sorted.length; i++)
          sorted[i].copyWith(sortOrder: i),
      ],
      showCategoryReorderHint: false,
    );
  }

  /// Hides the one-time category drag-reorder hint banner.
  void dismissCategoryReorderHint() {
    if (!state.showCategoryReorderHint) return;
    state = state.copyWith(showCategoryReorderHint: false);
  }

  /// Returns `false` if category still contains menu items so UI can guard deletion.
  bool deleteCategory(String categoryId) {
    if (state.itemCountForCategory(categoryId) > 0) {
      return false;
    }
    final remaining = state.categories.where((c) => c.id != categoryId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    state = state.copyWith(
      categories: [
        for (var i = 0; i < remaining.length; i++)
          remaining[i].copyWith(sortOrder: i),
      ],
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // Master Modifier Group Actions
  // ---------------------------------------------------------------------------

  ModifierGroup saveModifierGroup(ModifierGroup group) {
    final exists = state.modifierGroups.any((g) => g.id == group.id);
    if (exists) {
      state = state.copyWith(
        modifierGroups: [
          for (final g in state.modifierGroups)
            if (g.id == group.id) group else g,
        ],
      );
      return group;
    }

    final created = group.copyWith(
      id: group.id.isEmpty ? _uuid.v4() : group.id,
      sortOrder: state.modifierGroups.length,
    );
    state = state.copyWith(modifierGroups: [...state.modifierGroups, created]);
    return created;
  }

  void toggleModifierOptionAvailability(
    String groupId,
    String optionId,
    bool isAvailable,
  ) {
    state = state.copyWith(
      modifierGroups: [
        for (final group in state.modifierGroups)
          if (group.id == groupId)
            group.copyWith(
              options: [
                for (final opt in group.options)
                  if (opt.id == optionId)
                    opt.copyWith(isAvailable: isAvailable)
                  else
                    opt,
              ],
            )
          else
            group,
      ],
    );
  }

  void deleteModifierGroup(String groupId) {
    state = state.copyWith(
      modifierGroups: state.modifierGroups
          .where((g) => g.id != groupId)
          .toList(),
      items: [
        for (final item in state.items)
          if (item.modifierGroupIds.contains(groupId))
            item.copyWith(
              modifierGroupIds: item.modifierGroupIds
                  .where((id) => id != groupId)
                  .toList(),
            )
          else
            item,
      ],
    );
  }
}

/// Global Riverpod provider for the mock catalog management slice.
final catalogMockProvider =
    NotifierProvider<CatalogMockNotifier, CatalogMockState>(
      CatalogMockNotifier.new,
    );
