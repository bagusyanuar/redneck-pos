import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/menu_item_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/modifier_group_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/catalog_category_tab_section.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/catalog_menu_tab_section.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/catalog_modifier_tab_section.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/category_form_sheet.dart';

/// Active section tab inside [CatalogManagementPage].
enum CatalogManagementTab { menu, category, modifier }

/// Centralized back-office Catalog Management page featuring a clean underline
/// [TabBar] synced 1:1 with a swipeable, keep-alive [TabBarView] and an
/// isolated animated bottom CTA.
class CatalogManagementPage extends ConsumerStatefulWidget {
  const CatalogManagementPage({
    this.initialTab = CatalogManagementTab.menu,
    super.key,
  });

  final CatalogManagementTab initialTab;

  @override
  ConsumerState<CatalogManagementPage> createState() =>
      _CatalogManagementPageState();
}

class _CatalogManagementPageState extends ConsumerState<CatalogManagementPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: CatalogManagementTab.values.length,
      vsync: this,
      initialIndex: widget.initialTab.index,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openMenuForm([MenuItem? item]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => MenuItemFormPage(item: item)),
    );
  }

  void _openCategorySheet() {
    showCategoryFormSheet(context);
  }

  void _openModifierGroupForm([ModifierGroup? group]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModifierGroupFormPage(group: group),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final tabAnimation =
        _tabController.animation ?? const AlwaysStoppedAnimation(0.0);

    final counts = ref.watch(
      catalogMockProvider.select(
        (s) => (
          menuCount: s.items.length,
          categoryCount: s.categories.length,
          modifierCount: s.modifierGroups.length,
        ),
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Kelola Menu & Add-On')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: TabBar(
                  key: const ValueKey('catalog_management_tabs'),
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorWeight: 3,
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(
                      width: 3,
                      color: colorScheme.primary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                    insets: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  labelColor: colorScheme.onSurface,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  labelStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  splashBorderRadius: BorderRadius.circular(
                    PosTokens.controlRadiusMedium,
                  ),
                  tabs: [
                    _CatalogTabItem(
                      index: 0,
                      animation: tabAnimation,
                      label: 'Menu',
                      count: counts.menuCount,
                    ),
                    _CatalogTabItem(
                      index: 1,
                      animation: tabAnimation,
                      label: 'Kategori',
                      count: counts.categoryCount,
                    ),
                    _CatalogTabItem(
                      index: 2,
                      animation: tabAnimation,
                      label: 'Add-On',
                      count: counts.modifierCount,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _KeepAliveTabPage(
                      child: CatalogMenuTabSection(
                        onAddItem: _openMenuForm,
                        onEditItem: _openMenuForm,
                      ),
                    ),
                    _KeepAliveTabPage(
                      child: CatalogCategoryTabSection(
                        onAddCategory: _openCategorySheet,
                      ),
                    ),
                    _KeepAliveTabPage(
                      child: CatalogModifierTabSection(
                        onAddGroup: _openModifierGroupForm,
                        onEditGroup: _openModifierGroupForm,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _CatalogFloatingAddButton(
        controller: _tabController,
        onAddMenu: _openMenuForm,
        onAddCategory: _openCategorySheet,
        onAddModifierGroup: _openModifierGroupForm,
      ),
    );
  }
}

/// Keeps each tab subtree alive and wrapped in a [RepaintBoundary] so horizontal
/// [TabBarView] slides composite cached GPU layers without re-inflating cards.
class _KeepAliveTabPage extends StatefulWidget {
  const _KeepAliveTabPage({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTabPage> createState() => _KeepAliveTabPageState();
}

class _KeepAliveTabPageState extends State<_KeepAliveTabPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

/// Compact circular `+` action button at bottom-right so it stays in the
/// thumb zone without stretching across list card rows.
class _CatalogFloatingAddButton extends StatefulWidget {
  const _CatalogFloatingAddButton({
    required this.controller,
    required this.onAddMenu,
    required this.onAddCategory,
    required this.onAddModifierGroup,
  });

  final TabController controller;
  final VoidCallback onAddMenu;
  final VoidCallback onAddCategory;
  final VoidCallback onAddModifierGroup;

  @override
  State<_CatalogFloatingAddButton> createState() =>
      _CatalogFloatingAddButtonState();
}

class _CatalogFloatingAddButtonState extends State<_CatalogFloatingAddButton> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.controller.index;
    widget.controller.addListener(_onTabIndexChanged);
  }

  @override
  void didUpdateWidget(covariant _CatalogFloatingAddButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTabIndexChanged);
      _currentIndex = widget.controller.index;
      widget.controller.addListener(_onTabIndexChanged);
    }
  }

  void _onTabIndexChanged() {
    if (widget.controller.index != _currentIndex) {
      setState(() => _currentIndex = widget.controller.index);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTabIndexChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final tab = CatalogManagementTab.values[_currentIndex];

    final (label, onPressed) = switch (tab) {
      CatalogManagementTab.menu => ('Tambah Menu', widget.onAddMenu),
      CatalogManagementTab.category => (
        'Tambah Kategori',
        widget.onAddCategory,
      ),
      CatalogManagementTab.modifier => (
        'Tambah Add-On',
        widget.onAddModifierGroup,
      ),
    };

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.42)
                    : AppColors.espressoCharcoal.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: colorScheme.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('catalog_management_primary_cta'),
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 52,
                height: 52,
                child: Center(
                  child: Icon(
                    LucideIcons.plus,
                    size: 22,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogTabItem extends StatelessWidget {
  const _CatalogTabItem({
    required this.index,
    required this.animation,
    required this.label,
    required this.count,
  });

  final int index;
  final Animation<double> animation;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Tab(
      height: PosTokens.minTouchTarget,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = (1.0 - (animation.value - index).abs()).clamp(0.0, 1.0);
          final labelColor = Color.lerp(
            colorScheme.onSurfaceVariant,
            colorScheme.onSurface,
            t,
          );
          final pillBg = Color.lerp(
            colorScheme.surfaceContainer,
            colorScheme.primary,
            t,
          );
          final countColor = Color.lerp(
            colorScheme.onSurfaceVariant,
            colorScheme.onPrimary,
            t,
          );

          return Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: labelColor,
                    fontWeight: FontWeight.lerp(
                      FontWeight.w500,
                      FontWeight.w700,
                      t,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                ),
                child: Text(
                  '$count',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: countColor,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
