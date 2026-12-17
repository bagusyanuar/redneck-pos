import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/catalog_info_banner.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Tab 3 inside [CatalogManagementPage]: Reusable Master Data Add-On groups
/// with instant option availability toggles and edit navigation.
class CatalogModifierTabSection extends ConsumerWidget {
  const CatalogModifierTabSection({
    required this.onAddGroup,
    required this.onEditGroup,
    super.key,
  });

  final VoidCallback onAddGroup;
  final ValueChanged<ModifierGroup> onEditGroup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogMockProvider);
    final groups = [...catalog.modifierGroups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    if (groups.isEmpty) {
      return REmptyState(
        icon: LucideIcons.sparkles,
        title: 'Belum Ada Master Add-On Nih',
        description: 'Bikin sekali aja (misal Level Gula atau Topping), terus tinggal tempel ke banyak menu.',
        actionLabel: 'Tambah Grup Add-On',
        onAction: onAddGroup,
      );
    }

    return Column(
      children: [
        const CatalogInfoBanner(
          key: ValueKey('modifier_bulk_toggle_banner'),
          tone: CatalogInfoBannerTone.brand,
          icon: LucideIcons.layers,
          title: 'Bahan lagi habis?',
          description:
              'Tap aja opsinya di bawah buat matiin di semua menu sekaligus.',
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              PosTokens.screenPadding,
              4,
              PosTokens.screenPadding,
              PosTokens.screenPadding * 2 +
                  MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: groups.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final group = groups[index];
              final attachedCount = catalog.itemCountForModifierGroup(group.id);
              return RepaintBoundary(
                child: _ModifierGroupManageCard(
                  group: group,
                  attachedMenuCount: attachedCount,
                  onTap: () => onEditGroup(group),
                  onToggleOption: (option) {
                    final next = !option.isAvailable;
                    ref
                        .read(catalogMockProvider.notifier)
                        .toggleModifierOptionAvailability(
                          group.id,
                          option.id,
                          next,
                        );
                    RToast.show(
                      context,
                      message: next
                          ? 'Sip, opsi "${option.name}" aktif lagi!'
                          : 'Oke, opsi "${option.name}" ditandai habis dulu.',
                      tone: next ? RToastTone.success : RToastTone.warning,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModifierGroupManageCard extends StatelessWidget {
  const _ModifierGroupManageCard({
    required this.group,
    required this.attachedMenuCount,
    required this.onTap,
    required this.onToggleOption,
  });

  final ModifierGroup group;
  final int attachedMenuCount;
  final VoidCallback onTap;
  final ValueChanged<ModifierOption> onToggleOption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final availableAccent = isDark
        ? const Color(0xFF34D399)
        : AppColors.paidEmerald;
    final ruleLabel = _buildRuleLabel(group);
    final usageLabel = attachedMenuCount == 0
        ? 'Belum dipakai'
        : 'Dipakai $attachedMenuCount menu';

    return RCard(
      key: ValueKey('manage_modifier_card_${group.id}'),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                LucideIcons.pencil,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          if (group.options.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final option in group.options)
                  RBadge(
                    key: ValueKey('modifier_option_badge_${option.id}'),
                    size: RBadgeSize.small,
                    variant: RBadgeVariant.outlined,
                    tone: option.isAvailable
                        ? RBadgeTone.success
                        : RBadgeTone.error,
                    backgroundColor: option.isAvailable
                        ? availableAccent.withValues(alpha: 0.10)
                        : colorScheme.error.withValues(alpha: 0.08),
                    borderColor: option.isAvailable
                        ? availableAccent.withValues(alpha: 0.55)
                        : colorScheme.error.withValues(alpha: 0.50),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    showDot: true,
                    onTap: () => onToggleOption(option),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            option.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              decoration: option.isAvailable
                                  ? null
                                  : TextDecoration.lineThrough,
                              color: option.isAvailable
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (option.priceDelta > 0) ...[
                          const SizedBox(width: 4),
                          RMoneyText(
                            option.priceDelta,
                            currencyPrefix: '+Rp ',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: option.isAvailable
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  ruleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: group.isRequired
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: group.isRequired
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                usageLabel,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _buildRuleLabel(ModifierGroup group) {
    final isSingle = group.selectionMode == ModifierSelectionMode.single;
    if (isSingle) {
      return group.isRequired ? 'Wajib pilih 1' : 'Opsional • Pilih 1';
    }
    final max = group.maxSelections;
    if (group.isRequired) {
      return max != null ? 'Wajib pilih (maks. $max)' : 'Wajib pilih banyak';
    }
    return max != null ? 'Bebas pilih (maks. $max)' : 'Bebas pilih banyak';
  }
}
