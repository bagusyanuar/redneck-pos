/// Selection rule for a slot/group inside a [MenuItem] bundle.
///
/// MVP v1 UI exposes [fixed] bundles only, while keeping [single] and
/// [multiple] ready in the schema for zero-migration expansion to Choice Combos.
enum BundleSelectionMode { fixed, single, multiple }

/// Component item inside a [BundleGroup].
class BundleGroupItem {
  const BundleGroupItem({
    required this.id,
    required this.componentMenuId,
    this.componentVariantId,
    this.qty = 1,
    this.priceDelta = 0,
    this.sortOrder = 0,
  });

  final String id;
  final String componentMenuId;
  final String? componentVariantId;
  final int qty;
  final int priceDelta;
  final int sortOrder;

  BundleGroupItem copyWith({
    String? id,
    String? componentMenuId,
    String? componentVariantId,
    bool clearComponentVariant = false,
    int? qty,
    int? priceDelta,
    int? sortOrder,
  }) {
    return BundleGroupItem(
      id: id ?? this.id,
      componentMenuId: componentMenuId ?? this.componentMenuId,
      componentVariantId: clearComponentVariant
          ? null
          : (componentVariantId ?? this.componentVariantId),
      qty: qty ?? this.qty,
      priceDelta: priceDelta ?? this.priceDelta,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

/// Slot/group containing one or more [BundleGroupItem] entries in a bundle menu.
class BundleGroup {
  const BundleGroup({
    required this.id,
    required this.name,
    this.selectionMode = BundleSelectionMode.fixed,
    this.isRequired = true,
    this.sortOrder = 0,
    this.items = const [],
  });

  final String id;
  final String name;
  final BundleSelectionMode selectionMode;
  final bool isRequired;
  final int sortOrder;
  final List<BundleGroupItem> items;

  BundleGroup copyWith({
    String? id,
    String? name,
    BundleSelectionMode? selectionMode,
    bool? isRequired,
    int? sortOrder,
    List<BundleGroupItem>? items,
  }) {
    return BundleGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      selectionMode: selectionMode ?? this.selectionMode,
      isRequired: isRequired ?? this.isRequired,
      sortOrder: sortOrder ?? this.sortOrder,
      items: items ?? this.items,
    );
  }
}
