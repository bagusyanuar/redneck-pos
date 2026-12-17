import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

enum _AvailabilityFilter { all, available, soldOut }

/// Tab 1 inside [CatalogManagementPage]: Searchable & filterable vertical list
/// of menu items with compact status filter beside search and one-tap
/// availability switch.
class CatalogMenuTabSection extends ConsumerStatefulWidget {
  const CatalogMenuTabSection({
    required this.onEditItem,
    required this.onAddItem,
    super.key,
  });

  final ValueChanged<MenuItem> onEditItem;
  final VoidCallback onAddItem;

  @override
  ConsumerState<CatalogMenuTabSection> createState() =>
      _CatalogMenuTabSectionState();
}

class _CatalogMenuTabSectionState extends ConsumerState<CatalogMenuTabSection> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  _AvailabilityFilter _availabilityFilter = _AvailabilityFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MenuItem> _filterItems(List<MenuItem> items) {
    final normalizedQuery = _query.trim().toLowerCase();
    return items.where((item) {
      if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_availabilityFilter == _AvailabilityFilter.available &&
          !item.isAvailable) {
        return false;
      }
      if (_availabilityFilter == _AvailabilityFilter.soldOut &&
          item.isAvailable) {
        return false;
      }
      if (normalizedQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(normalizedQuery)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openStatusFilterSheet() async {
    final picked = await RBottomSheet.show<_AvailabilityFilter>(
      context: context,
      builder: (sheetContext) => RBottomSheet(
        title: 'Mau lihat menu yang mana?',
        subtitle: 'Pilih status biar gampang cek ketersediaan menu.',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusFilterOption(
              label: 'Semua Status',
              subtitle: 'Tampilin yang tersedia maupun yang lagi habis',
              selected: _availabilityFilter == _AvailabilityFilter.all,
              onTap: () =>
                  Navigator.of(sheetContext).pop(_AvailabilityFilter.all),
            ),
            _StatusFilterOption(
              label: 'Yang Tersedia Aja',
              subtitle: 'Sembunyiin menu yang lagi kosong dulu',
              selected: _availabilityFilter == _AvailabilityFilter.available,
              onTap: () =>
                  Navigator.of(sheetContext).pop(_AvailabilityFilter.available),
            ),
            _StatusFilterOption(
              label: 'Yang Lagi Habis',
              subtitle: 'Cek cepat menu buat diaktifin lagi nanti',
              selected: _availabilityFilter == _AvailabilityFilter.soldOut,
              onTap: () =>
                  Navigator.of(sheetContext).pop(_AvailabilityFilter.soldOut),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _availabilityFilter = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(
      catalogMockProvider.select(
        (s) => (items: s.items, categories: s.categories),
      ),
    );
    final categories = [...data.categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final categoryMap = <String, MenuCategory>{
      for (final c in categories) c.id: c,
    };
    final filteredItems = _filterItems(data.items);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PosTokens.screenPadding,
            12,
            PosTokens.screenPadding,
            8,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: RTextField(
                      key: const ValueKey('catalog_menu_search_field'),
                      controller: _searchController,
                      hint: 'Cari menu apa nih?',
                      size: RTextFieldSize.small,
                      variant: RTextFieldVariant.outlined,
                      prefixIcon: const Icon(LucideIcons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Bersihkan pencarian',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(LucideIcons.x, size: 16),
                            )
                          : null,
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusFilterButton(
                    filter: _availabilityFilter,
                    onTap: _openStatusFilterSheet,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    RChip(
                      label: 'Semua',
                      size: RChipSize.compact,
                      variant: RChipVariant.solid,
                      selected: _selectedCategoryId == null,
                      onTap: () => setState(() => _selectedCategoryId = null),
                    ),
                    const SizedBox(width: 8),
                    for (final category in categories) ...[
                      RChip(
                        label: category.name,
                        size: RChipSize.compact,
                        variant: RChipVariant.solid,
                        selected: _selectedCategoryId == category.id,
                        onTap: () =>
                            setState(() => _selectedCategoryId = category.id),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filteredItems.isEmpty
              ? REmptyState(
                  icon: LucideIcons.utensils,
                  title: data.items.isEmpty
                      ? 'Belum Ada Menu Nih'
                      : 'Menu Nggak Ketemu Nih',
                  description: data.items.isEmpty
                      ? 'Yuk, masukin menu andalanmu biar siap jualan di kasir!'
                      : 'Coba cek ejaan atau ubah filter kategorinya ya.',
                  actionLabel: data.items.isEmpty
                      ? 'Tambah Menu Pertama'
                      : 'Reset Filter',
                  onAction: data.items.isEmpty
                      ? widget.onAddItem
                      : () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _selectedCategoryId = null;
                            _availabilityFilter = _AvailabilityFilter.all;
                          });
                        },
                )
              : ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    PosTokens.screenPadding,
                    4,
                    PosTokens.screenPadding,
                    PosTokens.screenPadding * 2 +
                        MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: filteredItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final category = categoryMap[item.categoryId];
                    return RepaintBoundary(
                      child: _MenuItemManageCard(
                        item: item,
                        category: category,
                        onTap: () => widget.onEditItem(item),
                        onToggleAvailability: (next) {
                          ref
                              .read(catalogMockProvider.notifier)
                              .toggleMenuAvailability(item.id, next);
                          RToast.show(
                            context,
                            message: next
                                ? 'Sip, ${item.name} siap dijual lagi!'
                                : 'Oke, ${item.name} ditandai habis dulu.',
                            tone: next
                                ? RToastTone.success
                                : RToastTone.warning,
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

class _StatusFilterButton extends StatelessWidget {
  const _StatusFilterButton({required this.filter, required this.onTap});

  final _AvailabilityFilter filter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isFiltered = filter != _AvailabilityFilter.all;

    final activeLabel = switch (filter) {
      _AvailabilityFilter.all => null,
      _AvailabilityFilter.available => 'Tersedia',
      _AvailabilityFilter.soldOut => 'Habis',
    };

    return Tooltip(
      message: 'Filter status menu',
      child: Material(
        color: isFiltered ? colorScheme.primary : colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
          side: BorderSide(
            color: isFiltered
                ? colorScheme.primary
                : colorScheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('catalog_menu_status_filter_button'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
          child: Container(
            height: 42,
            constraints: const BoxConstraints(
              minWidth: PosTokens.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.slidersHorizontal,
                  size: 16,
                  color: isFiltered
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
                if (activeLabel != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    activeLabel,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusFilterOption extends StatelessWidget {
  const _StatusFilterOption({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return RListTile(
      title: label,
      subtitle: subtitle,
      showDivider: true,
      trailing: selected
          ? Icon(LucideIcons.check, size: 18, color: colorScheme.primary)
          : null,
      onTap: onTap,
    );
  }
}

class _MenuItemManageCard extends StatelessWidget {
  const _MenuItemManageCard({
    required this.item,
    required this.category,
    required this.onTap,
    required this.onToggleAvailability,
  });

  final MenuItem item;
  final MenuCategory? category;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleAvailability;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final hasRange = item.hasVariants && item.minPrice != item.maxPrice;

    return RCard(
      key: ValueKey('manage_menu_card_${item.id}'),
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MenuThumbnail(
            name: item.name,
            tone: item.monogramTone,
            hasMockPhoto: item.hasMockPhoto,
            isAvailable: item.isAvailable,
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
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: item.isAvailable
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (!item.isAvailable) ...[
                      const SizedBox(width: 6),
                      const RBadge(
                        label: 'Habis',
                        tone: RBadgeTone.error,
                        size: RBadgeSize.small,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                if (hasRange)
                  Row(
                    children: [
                      RMoneyText(
                        item.minPrice,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        ' – ',
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                      ),
                      Flexible(
                        child: RMoneyText(
                          item.maxPrice,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  RMoneyText(
                    item.minPrice,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (category != null)
                      RBadge(
                        label: category!.name,
                        tone: RBadgeTone.neutral,
                        size: RBadgeSize.small,
                      ),
                    if (item.hasVariants)
                      RBadge(
                        label: '${item.variants.length} Varian',
                        tone: RBadgeTone.info,
                        size: RBadgeSize.small,
                      ),
                    if (item.modifierGroupIds.isNotEmpty)
                      RBadge(
                        label: '${item.modifierGroupIds.length} Add-On',
                        tone: RBadgeTone.teal,
                        size: RBadgeSize.small,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          RSwitch(
            key: ValueKey('manage_menu_switch_${item.id}'),
            value: item.isAvailable,
            size: RSwitchSize.small,
            onChanged: onToggleAvailability,
          ),
        ],
      ),
    );
  }
}
