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

/// Quick actions surfaced when long-pressing a [CashierMenuCard].
enum CashierQuickAction { toggleAvailability, addWithNote, editMenu }

/// Long-press quick action sheet on the Cashier Grid for fast Sold-Out toggling,
/// adding plain items with a kitchen note, or jumping to Edit Menu.
class CashierQuickActionSheet extends StatelessWidget {
  const CashierQuickActionSheet({required this.item, super.key});

  final MenuItem item;

  static Future<CashierQuickAction?> show({
    required BuildContext context,
    required MenuItem item,
  }) {
    return RBottomSheet.show<CashierQuickAction>(
      context: context,
      builder: (_) => CashierQuickActionSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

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
                MenuThumbnail(
                  name: item.name,
                  tone: item.monogramTone,
                  hasMockPhoto: item.hasMockPhoto,
                  isAvailable: item.isAvailable,
                  size: 46,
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
                      RMoneyText(
                        item.minPrice,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
            key: const ValueKey('quick_action_toggle_availability'),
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
                    .pop(CashierQuickAction.toggleAvailability),
          ),
          RListTile(
            key: const ValueKey('quick_action_add_with_note'),
            leading: const Icon(LucideIcons.messageSquarePlus),
            title: 'Tambah dengan Catatan',
            subtitle: item.isAvailable
                ? 'Pilih varian/add-on atau tulis catatan dapur dulu'
                : 'Aktifkan menu ini dulu sebelum tambah pesanan',
            enabled: item.isAvailable,
            showDivider: true,
            onTap: item.isAvailable
                ? () =>
                      Navigator.of(context).pop(CashierQuickAction.addWithNote)
                : null,
          ),
          RListTile(
            key: const ValueKey('quick_action_edit_menu'),
            leading: const Icon(LucideIcons.pencil),
            title: 'Ubah Detail Menu',
            subtitle: 'Atur harga, varian, atau add-on menu ini',
            onTap: () => Navigator.of(context).pop(CashierQuickAction.editMenu),
          ),
        ],
      ),
    );
  }
}
