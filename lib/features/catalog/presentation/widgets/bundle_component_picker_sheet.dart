import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// Selected component item + optional locked variant returned by
/// [BundleComponentPickerSheet].
typedef BundleComponentPick = ({MenuItem item, MenuVariant? variant});

/// Searchable bottom sheet for picking a single-type [MenuItem] (and locking
/// its specific [MenuVariant] if applicable) to include inside a Menu Paket.
class BundleComponentPickerSheet extends StatefulWidget {
  const BundleComponentPickerSheet({required this.singleItems, super.key});

  final List<MenuItem> singleItems;

  static Future<BundleComponentPick?> show({
    required BuildContext context,
    required List<MenuItem> singleItems,
  }) {
    return RBottomSheet.show<BundleComponentPick>(
      context: context,
      builder: (_) => BundleComponentPickerSheet(singleItems: singleItems),
    );
  }

  @override
  State<BundleComponentPickerSheet> createState() =>
      _BundleComponentPickerSheetState();
}

class _BundleComponentPickerSheetState
    extends State<BundleComponentPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  MenuItem? _pendingVariantItem;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final pendingItem = _pendingVariantItem;

    if (pendingItem != null) {
      return RBottomSheet(
        title: 'Pilih Varian ${pendingItem.name}',
        subtitle: 'Kunci varian mana yang masuk ke dalam paket ini ya.',
        headerTrailing: TextButton.icon(
          onPressed: () => setState(() => _pendingVariantItem = null),
          icon: const Icon(LucideIcons.arrowLeft, size: 16),
          label: const Text('Ganti'),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < pendingItem.variants.length; i++) ...[
              Builder(
                builder: (context) {
                  final variant = pendingItem.variants[i];
                  return RListTile(
                    key: ValueKey('bundle_pick_variant_${variant.id}'),
                    title: variant.name,
                    subtitle: variant.isAvailable ? 'Tersedia' : 'Lagi habis',
                    trailing: RMoneyText(
                      variant.price,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                    showDivider: i < pendingItem.variants.length - 1,
                    onTap: () =>
                        Navigator.of(context)
                            .pop((item: pendingItem, variant: variant)),
                  );
                },
              ),
            ],
          ],
        ),
      );
    }

    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = widget.singleItems.where((item) {
      if (normalizedQuery.isEmpty) return true;
      return item.name.toLowerCase().contains(normalizedQuery);
    }).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return RBottomSheet(
      title: 'Tambah Isi Paket',
      subtitle: 'Pilih menu satuan yang mau dimasukin ke paket.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RTextField(
            key: const ValueKey('bundle_picker_search_field'),
            controller: _searchController,
            hint: 'Cari menu satuan...',
            size: RTextFieldSize.small,
            prefixIcon: const Icon(LucideIcons.search),
            suffixIcon: _query.isNotEmpty
                ? RFieldIconAction(
                    tooltip: 'Bersihkan pencarian',
                    onTap: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(LucideIcons.x, size: 16),
                  )
                : null,
            onChanged: (val) => setState(() => _query = val),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: REmptyState(
                icon: LucideIcons.utensils,
                title: 'Menu Nggak Ketemu Nih',
                description: 'Pastikan kamu sudah bikin menu satuan sebelum menyusun paket ya.',
              ),
            )
          else
            for (var i = 0; i < filtered.length; i++) ...[
              Builder(
                builder: (context) {
                  final item = filtered[i];
                  return RListTile(
                    key: ValueKey('bundle_pick_item_${item.id}'),
                    leading: MenuCardThumbnail(
                      isAvailable: item.isAvailable,
                      size: 42,
                      borderRadius: PosTokens.controlRadiusSmall,
                    ),
                    title: item.name,
                    subtitle: item.hasVariants
                        ? '${item.variants.length} varian • mulai ${RMoneyText.formatRupiah(item.minPrice)}'
                        : RMoneyText.formatRupiah(item.basePrice),
                    trailing: !item.isAvailable
                        ? const RBadge(
                            label: 'Habis',
                            tone: RBadgeTone.error,
                            size: RBadgeSize.small,
                          )
                        : (item.hasVariants
                              ? Icon(
                                  LucideIcons.chevronRight,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                )
                              : null),
                    showDivider: i < filtered.length - 1,
                    onTap: () {
                      if (item.hasVariants) {
                        setState(() => _pendingVariantItem = item);
                      } else {
                        Navigator.of(context).pop((item: item, variant: null));
                      }
                    },
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}
