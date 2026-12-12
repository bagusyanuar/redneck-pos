import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/category_form_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';

/// Tab 2 inside [CatalogManagementPage]: Category list with item counts,
/// active status, and simple up/down ordering without drag-gesture conflicts.
class CatalogCategoryTabSection extends ConsumerWidget {
  const CatalogCategoryTabSection({required this.onAddCategory, super.key});

  final VoidCallback onAddCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogMockProvider);
    final categories = [...catalog.categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    if (categories.isEmpty) {
      return REmptyState(
        icon: LucideIcons.folderTree,
        title: 'Belum Ada Kategori Nih',
        description: 'Yuk bikin kategori kayak Kopi, Makanan, atau Snack biar menu makin rapi.',
        actionLabel: 'Tambah Kategori Pertama',
        onAction: onAddCategory,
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
                  LucideIcons.arrowUpDown,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Atur urutan di sini biar sama kayak urutan filter di layar kasir.',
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
              PosTokens.screenPadding + 100,
            ),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final category = categories[index];
              final itemCount = catalog.itemCountForCategory(category.id);
              return RepaintBoundary(
                child: _CategoryManageCard(
                  category: category,
                  itemCount: itemCount,
                  isFirst: index == 0,
                  isLast: index == categories.length - 1,
                  onTap: () =>
                      showCategoryFormSheet(context, category: category),
                  onMoveUp: () => ref
                      .read(catalogMockProvider.notifier)
                      .moveCategory(category.id, -1),
                  onMoveDown: () => ref
                      .read(catalogMockProvider.notifier)
                      .moveCategory(category.id, 1),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryManageCard extends StatelessWidget {
  const _CategoryManageCard({
    required this.category,
    required this.itemCount,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final MenuCategory category;
  final int itemCount;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return RCard(
      key: ValueKey('manage_category_card_${category.id}'),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              LucideIcons.folder,
              size: 18,
              color: category.isActive
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: category.isActive
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (!category.isActive) ...[
                      const SizedBox(width: 6),
                      const RBadge(
                        label: 'Tersembunyi',
                        tone: RBadgeTone.neutral,
                        size: RBadgeSize.small,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$itemCount menu terhubung',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Geser naik',
            onPressed: isFirst ? null : onMoveUp,
            icon: const Icon(LucideIcons.chevronUp, size: 18),
          ),
          IconButton(
            tooltip: 'Geser turun',
            onPressed: isLast ? null : onMoveDown,
            icon: const Icon(LucideIcons.chevronDown, size: 18),
          ),
        ],
      ),
    );
  }
}
