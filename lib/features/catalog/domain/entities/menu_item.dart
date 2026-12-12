import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';

/// Visual monogram tone key when a menu item has no local photo.
enum MenuMonogramTone { terracotta, espresso, emerald, amber, cobalt, teal }

/// Sellable F&B menu item with optional per-item variants and attached master add-on groups.
class MenuItem {
  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.basePrice,
    this.description,
    this.hasMockPhoto = false,
    this.monogramTone = MenuMonogramTone.terracotta,
    this.isAvailable = true,
    this.trackStock = false,
    this.sortOrder = 0,
    this.variants = const [],
    this.modifierGroupIds = const [],
  });

  final String id;
  final String categoryId;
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

  bool get hasVariants => variants.isNotEmpty;

  /// Lowest active price for display in lists/cards.
  int get minPrice {
    if (variants.isEmpty) return basePrice;
    var minVal = variants.first.price;
    for (final v in variants.skip(1)) {
      if (v.price < minVal) minVal = v.price;
    }
    return minVal;
  }

  /// Highest active price for range display in management lists.
  int get maxPrice {
    if (variants.isEmpty) return basePrice;
    var maxVal = variants.first.price;
    for (final v in variants.skip(1)) {
      if (v.price > maxVal) maxVal = v.price;
    }
    return maxVal;
  }

  MenuItem copyWith({
    String? id,
    String? categoryId,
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
  }) {
    return MenuItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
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
    );
  }
}
