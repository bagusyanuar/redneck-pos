import 'package:redneck_pos/features/catalog/domain/entities/bundle_group.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';

/// Visual monogram tone key when a menu item has no local photo.
enum MenuMonogramTone { terracotta, espresso, emerald, amber, cobalt, teal }

/// Distinguishes standard single-item menus from combo/bundle menus.
enum MenuItemType { single, bundle }

/// Sellable F&B menu item (single or bundle) with optional per-item variants,
/// bundle slots, and attached master add-on groups.
class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.basePrice,
    this.categoryId,
    this.itemType = MenuItemType.single,
    this.description,
    this.hasMockPhoto = false,
    this.monogramTone = MenuMonogramTone.terracotta,
    this.isAvailable = true,
    this.trackStock = false,
    this.sortOrder = 0,
    this.variants = const [],
    this.modifierGroupIds = const [],
    this.bundleGroups = const [],
  });

  final String id;
  final String? categoryId;
  final MenuItemType itemType;
  final String name;
  final int basePrice;
  final String? description;
  final bool hasMockPhoto;
  final MenuMonogramTone monogramTone;
  final bool isAvailable;
  final bool trackStock;
  final int sortOrder;
  final List<MenuVariant> variants;
  final List<String> modifierGroupIds;
  final List<BundleGroup> bundleGroups;

  bool get isBundle => itemType == MenuItemType.bundle;
  bool get hasVariants => !isBundle && variants.isNotEmpty;

  /// Flattened component items across all [bundleGroups] for fixed-bundle views.
  List<BundleGroupItem> get bundleItems => [
    for (final group in bundleGroups) ...group.items,
  ];

  /// Lowest active price for display in lists/cards.
  int get minPrice {
    if (isBundle || variants.isEmpty) return basePrice;
    var minVal = variants.first.price;
    for (final v in variants.skip(1)) {
      if (v.price < minVal) minVal = v.price;
    }
    return minVal;
  }

  /// Highest active price for range display in management lists.
  int get maxPrice {
    if (isBundle || variants.isEmpty) return basePrice;
    var maxVal = variants.first.price;
    for (final v in variants.skip(1)) {
      if (v.price > maxVal) maxVal = v.price;
    }
    return maxVal;
  }

  MenuItem copyWith({
    String? id,
    String? categoryId,
    bool clearCategory = false,
    MenuItemType? itemType,
    String? name,
    int? basePrice,
    String? description,
    bool clearDescription = false,
    bool? hasMockPhoto,
    MenuMonogramTone? monogramTone,
    bool? isAvailable,
    bool? trackStock,
    int? sortOrder,
    List<MenuVariant>? variants,
    List<String>? modifierGroupIds,
    List<BundleGroup>? bundleGroups,
  }) {
    return MenuItem(
      id: id ?? this.id,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      itemType: itemType ?? this.itemType,
      name: name ?? this.name,
      basePrice: basePrice ?? this.basePrice,
      description: clearDescription ? null : (description ?? this.description),
      hasMockPhoto: hasMockPhoto ?? this.hasMockPhoto,
      monogramTone: monogramTone ?? this.monogramTone,
      isAvailable: isAvailable ?? this.isAvailable,
      trackStock: trackStock ?? this.trackStock,
      sortOrder: sortOrder ?? this.sortOrder,
      variants: variants ?? this.variants,
      modifierGroupIds: modifierGroupIds ?? this.modifierGroupIds,
      bundleGroups: bundleGroups ?? this.bundleGroups,
    );
  }
}
