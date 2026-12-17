import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';

/// Immutable snapshot of a selected add-on option attached to a [CartLineItem].
class CartModifierSelection {
  const CartModifierSelection({
    required this.groupId,
    required this.groupName,
    required this.optionId,
    required this.optionName,
    required this.priceDelta,
  });

  final String groupId;
  final String groupName;
  final String optionId;
  final String optionName;
  final int priceDelta;
}

/// Immutable snapshot of a component included inside a bundle [CartLineItem].
class CartBundleComponent {
  const CartBundleComponent({
    required this.menuItemId,
    required this.menuName,
    this.variantName,
    this.qty = 1,
  });

  final String menuItemId;
  final String menuName;
  final String? variantName;
  final int qty;

  String get displayLabel {
    final base = variantName != null ? '$menuName ($variantName)' : menuName;
    return qty > 1 ? '${qty}x $base' : base;
  }
}

/// Single line entry inside the ephemeral cashier cart mock state.
class CartLineItem {
  const CartLineItem({
    required this.lineKey,
    required this.menuItemId,
    required this.menuName,
    required this.unitBasePrice,
    required this.quantity,
    this.variantId,
    this.variantName,
    this.modifiers = const [],
    this.bundleComponents = const [],
    this.note,
  });

  final String lineKey;
  final String menuItemId;
  final String menuName;
  final int unitBasePrice;
  final int quantity;
  final String? variantId;
  final String? variantName;
  final List<CartModifierSelection> modifiers;
  final List<CartBundleComponent> bundleComponents;
  final String? note;

  bool get isBundle => bundleComponents.isNotEmpty;

  int get modifierTotalDelta {
    var sum = 0;
    for (final mod in modifiers) {
      sum += mod.priceDelta;
    }
    return sum;
  }

  int get unitPrice => unitBasePrice + modifierTotalDelta;
  int get lineTotal => unitPrice * quantity;

  CartLineItem copyWith({int? quantity}) {
    return CartLineItem(
      lineKey: lineKey,
      menuItemId: menuItemId,
      menuName: menuName,
      unitBasePrice: unitBasePrice,
      quantity: quantity ?? this.quantity,
      variantId: variantId,
      variantName: variantName,
      modifiers: modifiers,
      bundleComponents: bundleComponents,
      note: note,
    );
  }
}

/// Ephemeral cart state for the Cashier Catalog UI slice.
class CashierCartMockState {
  const CashierCartMockState({this.lines = const []});

  final List<CartLineItem> lines;

  int get totalItemCount {
    var total = 0;
    for (final line in lines) {
      total += line.quantity;
    }
    return total;
  }

  int get subtotalAmount {
    var total = 0;
    for (final line in lines) {
      total += line.lineTotal;
    }
    return total;
  }

  int quantityForMenuItem(String menuItemId) {
    var total = 0;
    for (final line in lines) {
      if (line.menuItemId == menuItemId) {
        total += line.quantity;
      }
    }
    return total;
  }

  CashierCartMockState copyWith({List<CartLineItem>? lines}) {
    return CashierCartMockState(lines: lines ?? this.lines);
  }
}

/// Interactive mock cart controller supporting quick tap adds, variants,
/// master add-on snapshots, kitchen notes, and quantity steppers.
class CashierCartMockNotifier extends Notifier<CashierCartMockState> {
  @override
  CashierCartMockState build() => const CashierCartMockState();

  static String _buildLineKey({
    required String menuItemId,
    String? variantId,
    required List<CartModifierSelection> modifiers,
    String? note,
  }) {
    final optionIds = modifiers.map((m) => m.optionId).toList()..sort();
    final normalizedNote = (note ?? '').trim().toLowerCase();
    return '$menuItemId|${variantId ?? ''}|${optionIds.join(',')}|$normalizedNote';
  }

  void addItem({
    required MenuItem item,
    MenuVariant? variant,
    List<CartModifierSelection> modifiers = const [],
    List<CartBundleComponent> bundleComponents = const [],
    String? note,
    int quantity = 1,
  }) {
    if (quantity <= 0) return;

    final trimmedNote = note?.trim();
    final cleanNote = (trimmedNote != null && trimmedNote.isNotEmpty)
        ? trimmedNote
        : null;
    final resolvedPrice = variant?.price ?? item.basePrice;
    final lineKey = _buildLineKey(
      menuItemId: item.id,
      variantId: variant?.id,
      modifiers: modifiers,
      note: cleanNote,
    );

    final existingIndex = state.lines.indexWhere((l) => l.lineKey == lineKey);
    if (existingIndex >= 0) {
      final updated = [...state.lines];
      final existing = updated[existingIndex];
      updated[existingIndex] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
      state = state.copyWith(lines: updated);
      return;
    }

    state = state.copyWith(
      lines: [
        ...state.lines,
        CartLineItem(
          lineKey: lineKey,
          menuItemId: item.id,
          menuName: item.name,
          unitBasePrice: resolvedPrice,
          quantity: quantity,
          variantId: variant?.id,
          variantName: variant?.name,
          modifiers: modifiers,
          bundleComponents: bundleComponents,
          note: cleanNote,
        ),
      ],
    );
  }

  void updateQuantity(String lineKey, int nextQuantity) {
    if (nextQuantity <= 0) {
      state = state.copyWith(
        lines: state.lines.where((l) => l.lineKey != lineKey).toList(),
      );
      return;
    }

    state = state.copyWith(
      lines: [
        for (final line in state.lines)
          if (line.lineKey == lineKey)
            line.copyWith(quantity: nextQuantity)
          else
            line,
      ],
    );
  }

  void clear() {
    if (state.lines.isEmpty) return;
    state = const CashierCartMockState();
  }
}

/// Converts a selected [ModifierGroup] + [ModifierOption] pair into a cart snapshot.
CartModifierSelection modifierSelectionFromOption(
  ModifierGroup group,
  ModifierOption option,
) {
  return CartModifierSelection(
    groupId: group.id,
    groupName: group.name,
    optionId: option.id,
    optionName: option.name,
    priceDelta: option.priceDelta,
  );
}

/// Global Riverpod provider for the mock cashier cart state.
final cashierCartMockProvider =
    NotifierProvider<CashierCartMockNotifier, CashierCartMockState>(
      CashierCartMockNotifier.new,
    );
