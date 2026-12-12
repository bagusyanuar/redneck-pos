/// Per-item price variant (one-to-many with [MenuItem]), e.g. Hot / Ice or S / M / L.
class MenuVariant {
  const MenuVariant({
    required this.id,
    required this.name,
    required this.price,
    this.isDefault = false,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final int price;
  final bool isDefault;
  final bool isAvailable;
  final int sortOrder;

  MenuVariant copyWith({
    String? id,
    String? name,
    int? price,
    bool? isDefault,
    bool? isAvailable,
    int? sortOrder,
  }) {
    return MenuVariant(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      isDefault: isDefault ?? this.isDefault,
      isAvailable: isAvailable ?? this.isAvailable,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
