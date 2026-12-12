import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/category_form_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';

/// Tab 2 inside [CatalogManagementPage]: Category list with item counts,
/// active status, and dedicated drag-handle reordering so card taps and
/// horizontal tab swipes remain conflict-free.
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
        icon: LucideIcons.tags,
        title: 'Belum Ada Kategori Nih',
        description: 'Yuk bikin kategori kayak Kopi, Makanan, atau Snack biar menu makin rapi.',
        actionLabel: 'Tambah Kategori Pertama',
        onAction: onAddCategory,
      );
    }

    final canReorder = categories.length > 1;
    final showHint = canReorder && catalog.showCategoryReorderHint;

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: showHint
              ? _CategoryReorderHintBanner(
                  onDismiss: () => ref
                      .read(catalogMockProvider.notifier)
                      .dismissCategoryReorderHint(),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: EdgeInsets.fromLTRB(
              PosTokens.screenPadding,
              showHint ? 8 : 12,
              PosTokens.screenPadding,
              PosTokens.screenPadding * 2,
            ),
            itemCount: categories.length,
            onReorderStart: (_) => HapticFeedback.mediumImpact(),
            onReorderItem: (oldIndex, newIndex) => ref
                .read(catalogMockProvider.notifier)
                .reorderCategory(oldIndex, newIndex),
            proxyDecorator: (child, index, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, proxyChild) {
                  final t = Curves.easeInOut.transform(animation.value);
                  final scale = lerpDouble(1.0, 1.02, t) ?? 1.0;
                  return Transform.scale(
                    scale: scale,
                    child: Material(
                      type: MaterialType.transparency,
                      child: proxyChild,
                    ),
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final category = categories[index];
              final itemCount = catalog.itemCountForCategory(category.id);
              return RepaintBoundary(
                key: ValueKey('category_reorder_item_${category.id}'),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: index == categories.length - 1 ? 0 : 10,
                  ),
                  child: _CategoryManageCard(
                    index: index,
                    category: category,
                    itemCount: itemCount,
                    canReorder: canReorder,
                    onTap: () =>
                        showCategoryFormSheet(context, category: category),
                  ),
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
    required this.index,
    required this.category,
    required this.itemCount,
    required this.canReorder,
    required this.onTap,
  });

  final int index;
  final MenuCategory category;
  final int itemCount;
  final bool canReorder;
  final VoidCallback onTap;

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
              LucideIcons.tags,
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
                  itemCount == 0 ? 'Belum ada menu' : 'Ada $itemCount menu',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (canReorder)
            ReorderableDragStartListener(
              key: ValueKey('category_drag_handle_${category.id}'),
              index: index,
              child: Semantics(
                label: 'Geser untuk urutkan ${category.name}',
                child: ColoredBox(
                  color: Colors.transparent,
                  child: SizedBox(
                    width: PosTokens.minTouchTarget,
                    height: PosTokens.minTouchTarget,
                    child: Center(
                      child: Icon(
                        LucideIcons.gripVertical,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryReorderHintBanner extends StatelessWidget {
  const _CategoryReorderHintBanner({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final infoAccent = isDark
        ? const Color(0xFF60A5FA)
        : AppColors.dineInCobalt;

    return Padding(
      key: const ValueKey('category_reorder_hint'),
      padding: const EdgeInsets.fromLTRB(
        PosTokens.screenPadding,
        12,
        PosTokens.screenPadding,
        0,
      ),
      child: RCard(
        variant: RCardVariant.tonal,
        borderRadius: PosTokens.controlRadiusLarge,
        backgroundColor: infoAccent.withValues(alpha: isDark ? 0.14 : 0.08),
        borderSide: BorderSide(
          color: infoAccent.withValues(alpha: isDark ? 0.28 : 0.18),
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: infoAccent.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                LucideIcons.gripVertical,
                size: 15,
                color: infoAccent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Geser ikon di kanan buat ngatur urutan filter di layar kasir.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.35,
                ),
              ),
            ),
            Tooltip(
              message: 'Tutup petunjuk',
              child: InkWell(
                key: const ValueKey('category_reorder_hint_dismiss'),
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: Icon(
                      LucideIcons.x,
                      size: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
