import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/cashier_cart_mock_provider.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_quantity_stepper.dart';
import 'package:redneck_pos/shared/widgets/r_radio.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// Result returned when the cashier confirms adding a customized item to cart.
class MenuOptionSheetResult {
  const MenuOptionSheetResult({
    required this.quantity,
    required this.modifiers,
    this.variant,
    this.note,
  });

  final MenuVariant? variant;
  final List<CartModifierSelection> modifiers;
  final String? note;
  final int quantity;
}

/// Bottom sheet for selecting item variants, master add-ons, kitchen note,
/// and quantity before adding to the cashier cart.
class MenuOptionSheet extends StatefulWidget {
  const MenuOptionSheet({
    required this.item,
    required this.modifierGroups,
    this.bundleComponents = const [],
    super.key,
  });

  final MenuItem item;
  final List<ModifierGroup> modifierGroups;
  final List<CartBundleComponent> bundleComponents;

  static Future<MenuOptionSheetResult?> show({
    required BuildContext context,
    required MenuItem item,
    required List<ModifierGroup> modifierGroups,
    List<CartBundleComponent> bundleComponents = const [],
  }) {
    return RBottomSheet.show<MenuOptionSheetResult>(
      context: context,
      builder: (_) => MenuOptionSheet(
        item: item,
        modifierGroups: modifierGroups,
        bundleComponents: bundleComponents,
      ),
    );
  }

  @override
  State<MenuOptionSheet> createState() => _MenuOptionSheetState();
}

class _MenuOptionSheetState extends State<MenuOptionSheet> {
  final TextEditingController _noteController = TextEditingController();
  MenuVariant? _selectedVariant;
  final Map<String, Set<String>> _selectedOptionIdsByGroup = {};
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _initDefaults();
  }

  void _initDefaults() {
    if (widget.item.variants.isNotEmpty) {
      final available = widget.item.variants.where((v) => v.isAvailable);
      MenuVariant? picked;
      for (final v in available) {
        if (v.isDefault) {
          picked = v;
          break;
        }
      }
      _selectedVariant =
          picked ?? (available.isNotEmpty ? available.first : null);
    }

    for (final group in widget.modifierGroups) {
      final selected = <String>{};
      if (group.selectionMode == ModifierSelectionMode.single &&
          group.isRequired) {
        final firstAvailable = group.options.where((o) => o.isAvailable);
        if (firstAvailable.isNotEmpty) {
          selected.add(firstAvailable.first.id);
        }
      }
      _selectedOptionIdsByGroup[group.id] = selected;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<CartModifierSelection> get _selectedModifierSnapshots {
    final result = <CartModifierSelection>[];
    for (final group in widget.modifierGroups) {
      final chosenIds = _selectedOptionIdsByGroup[group.id] ?? const {};
      for (final option in group.options) {
        if (chosenIds.contains(option.id)) {
          result.add(modifierSelectionFromOption(group, option));
        }
      }
    }
    return result;
  }

  int get _unitPrice {
    final base = _selectedVariant?.price ?? widget.item.basePrice;
    var modifierDelta = 0;
    for (final mod in _selectedModifierSnapshots) {
      modifierDelta += mod.priceDelta;
    }
    return base + modifierDelta;
  }

  bool get _isSelectionValid {
    if (widget.item.variants.isNotEmpty && _selectedVariant == null) {
      return false;
    }
    for (final group in widget.modifierGroups) {
      final chosenCount =
          (_selectedOptionIdsByGroup[group.id] ?? const {}).length;
      final minReq = group.isRequired && group.minSelections < 1
          ? 1
          : group.minSelections;
      if (chosenCount < minReq) return false;
      if (group.maxSelections != null && chosenCount > group.maxSelections!) {
        return false;
      }
    }
    return true;
  }

  void _selectSingleOption(ModifierGroup group, String? optionId) {
    if (optionId == null) return;
    setState(() {
      final current = _selectedOptionIdsByGroup[group.id] ?? <String>{};
      if (!group.isRequired && current.contains(optionId)) {
        _selectedOptionIdsByGroup[group.id] = <String>{};
      } else {
        _selectedOptionIdsByGroup[group.id] = {optionId};
      }
    });
  }

  void _toggleMultipleOption(
    ModifierGroup group,
    ModifierOption option,
    bool? checked,
  ) {
    final current = {...?_selectedOptionIdsByGroup[group.id]};
    if (checked == true) {
      if (group.maxSelections != null &&
          current.length >= group.maxSelections!) {
        return;
      }
      current.add(option.id);
    } else {
      current.remove(option.id);
    }
    setState(() {
      _selectedOptionIdsByGroup[group.id] = current;
    });
  }

  String _groupRuleLabel(ModifierGroup group) {
    if (group.selectionMode == ModifierSelectionMode.single) {
      return group.isRequired ? 'Wajib pilih 1' : 'Opsional • Pilih 1';
    }
    final max = group.maxSelections;
    if (group.isRequired) {
      return max != null ? 'Wajib • Maks. $max' : 'Wajib pilih';
    }
    return max != null ? 'Opsional • Maks. $max' : 'Opsional';
  }

  void _submit() {
    if (!_isSelectionValid) return;
    Navigator.of(context).pop(
      MenuOptionSheetResult(
        variant: _selectedVariant,
        modifiers: _selectedModifierSnapshots,
        note: _noteController.text,
        quantity: _quantity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final totalPrice = _unitPrice * _quantity;

    return RBottomSheet(
      title: widget.item.name,
      subtitle: widget.item.description,
      footer: Row(
        children: [
          RQuantityStepper(
            key: const ValueKey('menu_option_quantity_stepper'),
            quantity: _quantity,
            min: 1,
            onChanged: (next) => setState(() => _quantity = next),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RButton(
              key: const ValueKey('menu_option_add_button'),
              label: 'Tambah • ${RMoneyText.formatRupiah(totalPrice)}',
              disabled: !_isSelectionValid,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RCard(
            variant: RCardVariant.tonal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                MenuThumbnail(
                  name: widget.item.name,
                  tone: widget.item.monogramTone,
                  hasMockPhoto: widget.item.hasMockPhoto,
                  size: 48,
                  borderRadius: PosTokens.controlRadiusMedium,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedVariant != null
                            ? 'Varian ${_selectedVariant!.name}'
                            : (widget.bundleComponents.isNotEmpty
                                  ? 'Harga paket'
                                  : 'Harga per porsi'),
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      RMoneyText(
                        _unitPrice,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.bundleComponents.isNotEmpty) ...[
            const SizedBox(height: 12),
            RCard(
              variant: RCardVariant.tonal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Isi Paket',
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final comp in widget.bundleComponents)
                    Text(
                      '• ${comp.displayLabel}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (widget.item.variants.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Pilih Varian',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                const RBadge(
                  label: 'Wajib',
                  tone: RBadgeTone.primary,
                  size: RBadgeSize.small,
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final variant in widget.item.variants)
              RRadio<String>(
                key: ValueKey('variant_option_${variant.id}'),
                value: variant.id,
                groupValue: _selectedVariant?.id,
                onChanged: variant.isAvailable
                    ? (_) => setState(() => _selectedVariant = variant)
                    : null,
                label: variant.name,
                trailing: variant.isAvailable
                    ? RMoneyText(
                        variant.price,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : const RBadge(
                        label: 'Habis',
                        tone: RBadgeTone.error,
                        size: RBadgeSize.small,
                      ),
              ),
          ],
          for (final group in widget.modifierGroups) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                RBadge(
                  label: _groupRuleLabel(group),
                  tone: group.isRequired
                      ? RBadgeTone.warning
                      : RBadgeTone.neutral,
                  size: RBadgeSize.small,
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (group.selectionMode == ModifierSelectionMode.single)
              for (final option in group.options)
                _buildSingleModifierRow(group, option)
            else
              for (final option in group.options)
                _buildMultipleModifierRow(group, option),
          ],
          const SizedBox(height: 16),
          RTextField(
            key: const ValueKey('menu_option_note_field'),
            controller: _noteController,
            label: 'Catatan Dapur (Opsional)',
            hint: 'Contoh: less sugar, es dipisah, jangan pedas',
            size: RTextFieldSize.small,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildSingleModifierRow(ModifierGroup group, ModifierOption option) {
    final chosen = _selectedOptionIdsByGroup[group.id] ?? const {};
    final groupValue = chosen.isEmpty ? null : chosen.first;
    return RRadio<String>(
      key: ValueKey('modifier_single_${option.id}'),
      value: option.id,
      groupValue: groupValue,
      onChanged: option.isAvailable
          ? (value) => _selectSingleOption(group, value)
          : null,
      label: option.name,
      trailing: _modifierTrailing(option),
    );
  }

  Widget _buildMultipleModifierRow(ModifierGroup group, ModifierOption option) {
    final chosen = _selectedOptionIdsByGroup[group.id] ?? const {};
    final isSelected = chosen.contains(option.id);
    final maxReached =
        group.maxSelections != null &&
        chosen.length >= group.maxSelections! &&
        !isSelected;
    final canTap = option.isAvailable && !maxReached;

    return RCheckbox(
      key: ValueKey('modifier_multi_${option.id}'),
      value: isSelected,
      onChanged: canTap
          ? (checked) => _toggleMultipleOption(group, option, checked)
          : null,
      label: option.name,
      trailing: _modifierTrailing(option),
    );
  }

  Widget? _modifierTrailing(ModifierOption option) {
    if (!option.isAvailable) {
      return const RBadge(
        label: 'Habis',
        tone: RBadgeTone.error,
        size: RBadgeSize.small,
      );
    }
    if (option.priceDelta <= 0) return null;
    return RMoneyText(
      option.priceDelta,
      showPositiveSign: true,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
