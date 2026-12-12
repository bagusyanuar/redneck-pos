import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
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
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PosTokens.screenPadding,
            12,
            PosTokens.screenPadding,
            8,
          ),
          child: RCard(
            variant: RCardVariant.tonal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  LucideIcons.layers,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bahan lagi kosong? Tap opsinya buat matiin di semua menu sekaligus.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              PosTokens.screenPadding,
              4,
              PosTokens.screenPadding,
              PosTokens.screenPadding * 2,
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
    final isSingle = group.selectionMode == ModifierSelectionMode.single;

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
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              RBadge(
                label: isSingle ? 'Pilih 1' : 'Pilih Banyak',
                tone: RBadgeTone.info,
                size: RBadgeSize.small,
              ),
              RBadge(
                label: group.isRequired ? 'Wajib' : 'Opsional',
                tone: group.isRequired
                    ? RBadgeTone.warning
                    : RBadgeTone.neutral,
                size: RBadgeSize.small,
              ),
              if (!isSingle && group.maxSelections != null)
                RBadge(
                  label: 'Maks ${group.maxSelections}',
                  tone: RBadgeTone.neutral,
                  size: RBadgeSize.small,
                ),
              RBadge(
                label: attachedMenuCount == 0
                    ? 'Belum dipakai'
                    : 'Dipakai $attachedMenuCount menu',
                tone: attachedMenuCount == 0
                    ? RBadgeTone.neutral
                    : RBadgeTone.teal,
                size: RBadgeSize.small,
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
                  RChip(
                    size: RChipSize.small,
                    variant: RChipVariant.outlined,
                    tone: option.isAvailable
                        ? RChipTone.success
                        : RChipTone.error,
                    selected: option.isAvailable,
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
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
