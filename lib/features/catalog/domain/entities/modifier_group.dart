/// Selection cardinality for a reusable [ModifierGroup].
enum ModifierSelectionMode { single, multiple }

/// Single add-on choice inside a [ModifierGroup] (e.g. "Less Sugar", "Keju +Rp 4.000").
class ModifierOption {
  const ModifierOption({
    required this.id,
    required this.name,
    this.priceDelta = 0,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final int priceDelta;
  final bool isAvailable;
  final int sortOrder;

  ModifierOption copyWith({
    String? id,
    String? name,
    int? priceDelta,
    bool? isAvailable,
    int? sortOrder,
  }) {
    return ModifierOption(
      id: id ?? this.id,
      name: name ?? this.name,
      priceDelta: priceDelta ?? this.priceDelta,
      isAvailable: isAvailable ?? this.isAvailable,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

/// Reusable Master Data add-on group attachable to multiple [MenuItem]s.
class ModifierGroup {
  const ModifierGroup({
    required this.id,
    required this.name,
    this.selectionMode = ModifierSelectionMode.multiple,
    this.isRequired = false,
    this.minSelections = 0,
    this.maxSelections,
    this.sortOrder = 0,
    this.options = const [],
  });

  final String id;
  final String name;
  final ModifierSelectionMode selectionMode;
  final bool isRequired;
  final int minSelections;
  final int? maxSelections;
  final int sortOrder;
  final List<ModifierOption> options;

  ModifierGroup copyWith({
    String? id,
    String? name,
    ModifierSelectionMode? selectionMode,
    bool? isRequired,
    int? minSelections,
    int? maxSelections,
    bool clearMaxSelections = false,
    int? sortOrder,
    List<ModifierOption>? options,
  }) {
    return ModifierGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      selectionMode: selectionMode ?? this.selectionMode,
      isRequired: isRequired ?? this.isRequired,
      minSelections: minSelections ?? this.minSelections,
      maxSelections: clearMaxSelections
          ? null
          : (maxSelections ?? this.maxSelections),
      sortOrder: sortOrder ?? this.sortOrder,
      options: options ?? this.options,
    );
  }
}
