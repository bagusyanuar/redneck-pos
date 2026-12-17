import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_manage_quick_action_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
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
    required this.onDuplicateItem,
    required this.onAddItem,
    super.key,
  });

  final ValueChanged<MenuItem> onEditItem;
  final ValueChanged<MenuItem> onDuplicateItem;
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

  List<MenuItem> _filterItems(CatalogMockState catalog) {
    final normalizedQuery = _query.trim().toLowerCase();
    return catalog.items.where((item) {
      if (_selectedCategoryId == CatalogMockState.bundleFilterId) {
        if (!item.isBundle) return false;
      } else if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      final effectiveAvailable = catalog.isEffectivelyAvailable(item);
      if (_availabilityFilter == _AvailabilityFilter.available &&
          !effectiveAvailable) {
        return false;
      }
      if (_availabilityFilter == _AvailabilityFilter.soldOut &&
          effectiveAvailable) {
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

  void _toggleAvailability(MenuItem item, bool next) {
    if (next && item.isBundle) {
      final catalog = ref.read(catalogMockProvider);
      final blockedBy = catalog.unavailabilityReason(
        item.copyWith(isAvailable: true),
      );
      if (blockedBy != null) {
        RToast.show(
          context,
          message:
              'Aktifin $blockedBy dulu ya biar paket ini bisa dijual lagi.',
          tone: RToastTone.warning,
        );
        return;
      }
    }
    ref
        .read(catalogMockProvider.notifier)
        .toggleMenuAvailability(item.id, next);
    RToast.show(
      context,
      message: next
          ? 'Sip, ${item.name} siap dijual lagi!'
          : 'Oke, ${item.name} ditandai habis dulu.',
      tone: next ? RToastTone.success : RToastTone.warning,
    );
  }

  Future<void> _handleLongPress(MenuItem item) async {
    HapticFeedback.mediumImpact();
    final action = await MenuManageQuickActionSheet.show(
      context: context,
      item: item,
    );
    if (action == null || !mounted) return;

    switch (action) {
      case MenuManageQuickAction.toggleAvailability:
        _toggleAvailability(item, !item.isAvailable);
      case MenuManageQuickAction.duplicate:
        widget.onDuplicateItem(item);
      case MenuManageQuickAction.edit:
        widget.onEditItem(item);
      case MenuManageQuickAction.delete:
        final blockingBundles = ref
            .read(catalogMockProvider)
            .bundlesUsingMenuItem(item.id);
        if (blockingBundles.isNotEmpty) {
          RToast.show(
            context,
            message:
                'Menu ini masih dipakai di ${blockingBundles.first.name}. Ubah paketnya dulu ya.',
            tone: RToastTone.warning,
          );
          return;
        }
        final confirmed = await RConfirmDialog.show(
          context,
          title: 'Hapus Menu Ini?',
          message:
              'Menu "${item.name}" bakal dihapus dari kasir. Tenang, catatan penjualan lama tetap aman kok.',
          confirmLabel: 'Hapus Menu',
          tone: RConfirmDialogTone.danger,
        );
        if (!confirmed || !mounted) return;
        ref.read(catalogMockProvider.notifier).deleteMenuItem(item.id);
        RToast.show(
          context,
          message: 'Oke, menu "${item.name}" udah dihapus.',
          tone: RToastTone.success,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogMockProvider);
    final categories = [...catalog.categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final categoryMap = <String, MenuCategory>{
      for (final c in categories) c.id: c,
    };
    final effectiveSelectedCategoryId =
        (_selectedCategoryId == CatalogMockState.bundleFilterId &&
                catalog.hasBundles) ||
            categoryMap.containsKey(_selectedCategoryId)
        ? _selectedCategoryId
        : null;
    final filteredItems = _filterItems(catalog);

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
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            ? RFieldIconAction(
                                tooltip: 'Bersihkan pencarian',
                                onTap: () {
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
                      selected: effectiveSelectedCategoryId == null,
                      onTap: () => setState(() => _selectedCategoryId = null),
                    ),
                    const SizedBox(width: 8),
                    if (catalog.hasBundles) ...[
                      RChip(
                        key: const ValueKey('catalog_menu_chip_bundle'),
                        label: 'Paket',
                        size: RChipSize.compact,
                        variant: RChipVariant.solid,
                        selected:
                            effectiveSelectedCategoryId ==
                            CatalogMockState.bundleFilterId,
                        onTap: () => setState(
                          () => _selectedCategoryId =
                              CatalogMockState.bundleFilterId,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    for (final category in categories) ...[
                      RChip(
                        label: category.name,
                        size: RChipSize.compact,
                        variant: RChipVariant.solid,
                        selected: effectiveSelectedCategoryId == category.id,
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
                  title: catalog.items.isEmpty
                      ? 'Belum Ada Menu Nih'
                      : 'Menu Nggak Ketemu Nih',
                  description: catalog.items.isEmpty
                      ? 'Yuk, masukin menu andalanmu biar siap jualan di kasir!'
                      : 'Coba cek ejaan atau ubah filter kategorinya ya.',
                  actionLabel: catalog.items.isEmpty
                      ? 'Tambah Menu Pertama'
                      : 'Reset Filter',
                  onAction: catalog.items.isEmpty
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
                    final category = item.categoryId != null
                        ? categoryMap[item.categoryId!]
                        : null;
                    final effectiveAvailable = catalog.isEffectivelyAvailable(
                      item,
                    );
                    final bundleSummary = item.isBundle
                        ? catalog.formatBundleSummary(item)
                        : null;
                    return RepaintBoundary(
                      child: _MenuItemManageCard(
                        item: item,
                        category: category,
                        effectiveAvailable: effectiveAvailable,
                        bundleSummary: bundleSummary,
                        onTap: () => widget.onEditItem(item),
                        onLongPress: () => _handleLongPress(item),
                        onToggleAvailability: (next) =>
                            _toggleAvailability(item, next),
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
          borderRadius: BorderRadius.circular(PosTokens.controlRadiusSmall),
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
          borderRadius: BorderRadius.circular(PosTokens.controlRadiusSmall),
          child: Container(
            constraints: const BoxConstraints(
              minWidth: PosTokens.minTouchTarget,
              minHeight: PosTokens.controlHeightSmall,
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
    required this.effectiveAvailable,
    required this.bundleSummary,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleAvailability,
  });

  final MenuItem item;
  final MenuCategory? category;
  final bool effectiveAvailable;
  final String? bundleSummary;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<bool> onToggleAvailability;

  String? _resolveSubtitle() {
    if (item.isBundle) {
      final parts = <String>[
        bundleSummary ?? 'Paket',
        if (category != null && category!.name.trim().isNotEmpty)
          category!.name.trim(),
        if (item.modifierGroupIds.isNotEmpty)
          '${item.modifierGroupIds.length} add-on',
      ];
      return parts.join(' • ');
    }
    final parts = <String>[
      if (category != null && category!.name.trim().isNotEmpty)
        category!.name.trim(),
      if (item.variants.isNotEmpty) '${item.variants.length} varian',
      if (item.modifierGroupIds.isNotEmpty)
        '${item.modifierGroupIds.length} add-on',
    ];
    if (parts.isNotEmpty) {
      return parts.join(' • ');
    }
    final description = item.description?.trim();
    if (description != null && description.isNotEmpty) {
      return description;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.4);
    final contentMinHeight = 88.0 + ((textScale - 1.0) * 44.0);
    final hasPriceRange = item.hasVariants && item.minPrice != item.maxPrice;
    final subtitle = _resolveSubtitle();
    final priceColor = effectiveAvailable
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;
    final priceStyle = textTheme.titleSmall?.copyWith(
      height: 1.15,
      fontWeight: FontWeight.w800,
      color: priceColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return RCard(
      variant: RCardVariant.elevated,
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('manage_menu_card_${item.id}'),
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(PosTokens.cardRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MenuCardThumbnail(isAvailable: effectiveAvailable),
              const SizedBox(width: 12),
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: contentMinHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.18,
                                    color: effectiveAvailable
                                        ? colorScheme.onSurface
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (!effectiveAvailable) ...[
                                const SizedBox(width: 8),
                                const RBadge(
                                  label: 'Habis',
                                  tone: RBadgeTone.error,
                                  variant: RBadgeVariant.tonal,
                                  size: RBadgeSize.small,
                                ),
                              ],
                            ],
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: hasPriceRange
                                ? Align(
                                    alignment: Alignment.centerLeft,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '${RMoneyText.formatRupiah(item.minPrice)} – ${RMoneyText.formatRupiah(item.maxPrice, prefix: '')}',
                                        maxLines: 1,
                                        style: priceStyle,
                                      ),
                                    ),
                                  )
                                : RMoneyText(item.minPrice, style: priceStyle),
                          ),
                          const SizedBox(width: 4),
                          RSwitch(
                            key: ValueKey('manage_menu_switch_${item.id}'),
                            value: item.isAvailable,
                            size: RSwitchSize.small,
                            onChanged: onToggleAvailability,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
