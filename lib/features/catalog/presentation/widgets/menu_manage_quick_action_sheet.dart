import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// Quick actions surfaced when long-pressing a menu card in Back-Office management.
enum MenuManageQuickAction { toggleAvailability, duplicate, edit, delete }

/// Long-press quick action sheet on [CatalogMenuTabSection] for fast
/// availability toggle, menu duplication, detail editing, or deletion.
class MenuManageQuickActionSheet extends StatelessWidget {
  const MenuManageQuickActionSheet({required this.item, super.key});

  final MenuItem item;

  static Future<MenuManageQuickAction?> show({
    required BuildContext context,
    required MenuItem item,
  }) {
    return RBottomSheet.show<MenuManageQuickAction>(
      context: context,
      builder: (_) => MenuManageQuickActionSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final hasPriceRange = item.hasVariants && item.minPrice != item.maxPrice;
    final priceStyle = textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return RBottomSheet(
      title: 'Aksi Cepat',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RCard(
            variant: RCardVariant.tonal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                MenuCardThumbnail(
                  isAvailable: item.isAvailable,
                  size: 48,
                  borderRadius: PosTokens.controlRadiusMedium,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (hasPriceRange)
                        Text(
                          '${RMoneyText.formatRupiah(item.minPrice)} – ${RMoneyText.formatRupiah(item.maxPrice, prefix: '')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: priceStyle,
                        )
                      else
                        RMoneyText(item.minPrice, style: priceStyle),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RBadge(
                  label: item.isAvailable ? 'Tersedia' : 'Habis',
                  tone: item.isAvailable
                      ? RBadgeTone.success
                      : RBadgeTone.error,
                  size: RBadgeSize.small,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          RListTile(
            key: const ValueKey('manage_quick_action_toggle_availability'),
            leading: Icon(
              item.isAvailable
                  ? LucideIcons.packageX
                  : LucideIcons.packageCheck,
              color: item.isAvailable ? colorScheme.error : colorScheme.primary,
            ),
            title: item.isAvailable ? 'Tandai Habis' : 'Tandai Tersedia',
            subtitle: item.isAvailable
                ? 'Sembunyikan sementara dari kasir pas stok kosong'
                : 'Aktifkan lagi biar bisa langsung dipesan',
            showDivider: true,
            onTap: () =>
                Navigator.of(context)
                    .pop(MenuManageQuickAction.toggleAvailability),
          ),
          RListTile(
            key: const ValueKey('manage_quick_action_duplicate'),
            leading: const Icon(LucideIcons.copy),
            title: 'Duplikat Menu',
            subtitle: 'Bikin menu baru pakai varian & add-on yang sama',
            showDivider: true,
            onTap: () =>
                Navigator.of(context).pop(MenuManageQuickAction.duplicate),
          ),
          RListTile(
            key: const ValueKey('manage_quick_action_edit'),
            leading: const Icon(LucideIcons.pencil),
            title: 'Ubah Detail Menu',
            subtitle: 'Atur nama, harga, varian, atau add-on',
            showDivider: true,
            onTap: () => Navigator.of(context).pop(MenuManageQuickAction.edit),
          ),
          RListTile(
            key: const ValueKey('manage_quick_action_delete'),
            leading: Icon(LucideIcons.trash2, color: colorScheme.error),
            title: 'Hapus Menu',
            subtitle: 'Hapus permanen dari daftar menu toko',
            onTap: () =>
                Navigator.of(context).pop(MenuManageQuickAction.delete),
          ),
        ],
      ),
    );
  }
}
