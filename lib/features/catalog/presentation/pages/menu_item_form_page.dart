import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/utils/rupiah_input_formatter.dart';
import 'package:redneck_pos/features/catalog/domain/entities/bundle_group.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/modifier_group_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/bundle_component_picker_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/category_form_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/variant_combination_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_quantity_stepper.dart';
import 'package:redneck_pos/shared/widgets/r_segmented_control.dart';
import 'package:redneck_pos/shared/widgets/r_select_field.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

const _uuid = Uuid();

class _VariantDraft {
  _VariantDraft({
    required this.id,
    required this.nameController,
    required this.priceController,
    required this.isDefault,
  });

  final String id;
  final TextEditingController nameController;
  final TextEditingController priceController;
  bool isDefault;

  void dispose() {
    nameController.dispose();
    priceController.dispose();
  }
}

/// Full-screen Add / Edit Menu Item form showcasing per-item variants
/// (one-to-many with quick presets) + attachable Master Data Add-On groups.
class MenuItemFormPage extends ConsumerStatefulWidget {
  const MenuItemFormPage({this.item, this.duplicateFrom, super.key})
    : assert(
        item == null || duplicateFrom == null,
        'Cannot pass both item and duplicateFrom.',
      );

  final MenuItem? item;
  final MenuItem? duplicateFrom;

  @override
  ConsumerState<MenuItemFormPage> createState() => _MenuItemFormPageState();
}

class _MenuItemFormPageState extends ConsumerState<MenuItemFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _basePriceController;

  String? _categoryId;
  late MenuItemType _itemType;
  late bool _hasMockPhoto;
  late MenuMonogramTone _monogramTone;
  late bool _hasVariants;
  late bool _isAvailable;
  late bool _trackStock;
  late final List<_VariantDraft> _variants;
  late final List<BundleGroupItem> _bundleItems;
  late final Set<String> _selectedModifierGroupIds;

  bool get _isEditing => widget.item != null;
  bool get _isDuplicating => widget.duplicateFrom != null;
  bool get _isBundle => _itemType == MenuItemType.bundle;

  @override
  void initState() {
    super.initState();
    final seed = widget.item ?? widget.duplicateFrom;
    final catalog = ref.read(catalogMockProvider);

    _itemType = seed?.itemType ?? MenuItemType.single;

    final initialName = widget.item != null
        ? widget.item!.name
        : (widget.duplicateFrom != null
              ? '${widget.duplicateFrom!.name} (Salinan)'
              : '');

    _nameController = TextEditingController(text: initialName);
    _descriptionController = TextEditingController(
      text: seed?.description ?? '',
    );
    _basePriceController = TextEditingController(
      text: seed != null && (seed.isBundle || !seed.hasVariants)
          ? RupiahInputFormatter.formatAmount(seed.basePrice)
          : '',
    );

    _categoryId = seed != null
        ? seed.categoryId
        : (catalog.categories.isNotEmpty ? catalog.categories.first.id : null);
    _hasMockPhoto = seed?.hasMockPhoto ?? false;
    _monogramTone = seed?.monogramTone ?? MenuMonogramTone.terracotta;
    _hasVariants = seed?.hasVariants ?? false;
    _isAvailable = seed?.isAvailable ?? true;
    _trackStock = seed?.trackStock ?? false;
    _selectedModifierGroupIds = {...?seed?.modifierGroupIds};

    if (seed != null && seed.bundleItems.isNotEmpty) {
      _bundleItems = [
        for (final item in seed.bundleItems)
          _isEditing ? item : item.copyWith(id: _uuid.v4()),
      ];
    } else {
      _bundleItems = [];
    }

    if (seed != null && seed.variants.isNotEmpty) {
      _variants = [
        for (final v in seed.variants)
          _VariantDraft(
            id: _isEditing ? v.id : _uuid.v4(),
            nameController: TextEditingController(text: v.name),
            priceController: TextEditingController(
              text: RupiahInputFormatter.formatAmount(v.price),
            ),
            isDefault: v.isDefault,
          ),
      ];
    } else {
      _variants = [_createVariantDraft(isDefault: true)];
    }
  }

  _VariantDraft _createVariantDraft({
    String name = '',
    String price = '',
    bool isDefault = false,
  }) {
    return _VariantDraft(
      id: _uuid.v4(),
      nameController: TextEditingController(text: name),
      priceController: TextEditingController(text: price),
      isDefault: isDefault,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _basePriceController.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  void _applyVariantPreset(List<String> presetNames) {
    final addedNames = <String>[];
    setState(() {
      final hasOnlyBlankRow =
          _variants.length == 1 &&
          _variants.first.nameController.text.trim().isEmpty &&
          _variants.first.priceController.text.trim().isEmpty;

      if (hasOnlyBlankRow) {
        for (final v in _variants) {
          v.dispose();
        }
        _variants.clear();
      }

      final existingNames = _variants
          .map((v) => v.nameController.text.trim().toLowerCase())
          .toSet();

      for (final name in presetNames) {
        if (existingNames.add(name.toLowerCase())) {
          addedNames.add(name);
          _variants.add(
            _createVariantDraft(name: name, isDefault: _variants.isEmpty),
          );
        }
      }
    });

    RToast.show(
      context,
      message: addedNames.isNotEmpty
          ? 'Sip, varian ${addedNames.join(' & ')} ditambahin!'
          : 'Varian ${presetNames.join(' & ')} udah ada di daftar kok.',
      tone: addedNames.isNotEmpty ? RToastTone.success : RToastTone.info,
    );
  }

  void _addVariantRow() {
    setState(() {
      _variants.add(_createVariantDraft(isDefault: _variants.isEmpty));
    });
  }

  Future<void> _openVariantCombinationSheet() async {
    final seedDim1 = _variants
        .map((v) => v.nameController.text.trim())
        .where((name) => name.isNotEmpty && !name.contains('•'))
        .toList()
        .join(', ');

    final combos = await VariantCombinationSheet.show(
      context: context,
      initialDimension1: seedDim1,
    );
    if (combos == null || combos.isEmpty || !mounted) return;

    final catalog = ref.read(catalogMockProvider);
    final incomingNames = combos.map((c) => c.name.toLowerCase()).toSet();

    for (final existing in _variants) {
      final existingName = existing.nameController.text.trim().toLowerCase();
      if (!incomingNames.contains(existingName)) {
        final blocking = catalog.bundlesUsingVariant(existing.id);
        if (blocking.isNotEmpty) {
          RToast.show(
            context,
            message:
                'Varian "${existing.nameController.text.trim()}" masih dipakai di ${blocking.first.name}. Ubah paketnya dulu ya.',
            tone: RToastTone.warning,
          );
          return;
        }
      }
    }

    final exactByName = <String, _VariantDraft>{};
    final priceByName = <String, String>{};
    for (final existing in _variants) {
      final key = existing.nameController.text.trim().toLowerCase();
      if (key.isEmpty) continue;
      exactByName[key] = existing;
      final priceText = existing.priceController.text.trim();
      if (priceText.isNotEmpty) {
        priceByName[key] = priceText;
      }
    }

    final reusedIds = <String>{};
    final nextDrafts = <_VariantDraft>[];
    for (var i = 0; i < combos.length; i++) {
      final combo = combos[i];
      final match = exactByName[combo.name.toLowerCase()];
      if (match != null) {
        reusedIds.add(match.id);
        nextDrafts.add(match);
      } else {
        final seededPrice = priceByName[combo.dimension1.toLowerCase()] ?? '';
        nextDrafts.add(
          _createVariantDraft(
            name: combo.name,
            price: seededPrice,
            isDefault: i == 0,
          ),
        );
      }
    }

    if (nextDrafts.isNotEmpty && !nextDrafts.any((d) => d.isDefault)) {
      nextDrafts.first.isDefault = true;
    }

    setState(() {
      for (final old in _variants) {
        if (!reusedIds.contains(old.id)) {
          old.dispose();
        }
      }
      _variants
        ..clear()
        ..addAll(nextDrafts);
    });

    RToast.show(
      context,
      message: 'Sip, ${combos.length} kombinasi varian siap dicek!',
      tone: RToastTone.success,
    );
  }

  void _removeVariantRow(int index) {
    final targetVariantId = _variants[index].id;
    final blockingBundles = ref
        .read(catalogMockProvider)
        .bundlesUsingVariant(targetVariantId);
    if (blockingBundles.isNotEmpty) {
      RToast.show(
        context,
        message:
            'Varian ini masih dipakai di ${blockingBundles.first.name}. Ubah paketnya dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }
    if (_variants.length <= 1) {
      RToast.show(
        context,
        message: 'Minimal harus ada 1 varian ya.',
        tone: RToastTone.warning,
      );
      return;
    }
    setState(() {
      final removed = _variants.removeAt(index);
      final wasDefault = removed.isDefault;
      removed.dispose();
      if (wasDefault && _variants.isNotEmpty) {
        _variants.first.isDefault = true;
      }
    });
  }

  Future<void> _pickBundleComponent(CatalogMockState catalog) async {
    final singleItems = catalog.items.where((i) => !i.isBundle).toList();
    final pick = await BundleComponentPickerSheet.show(
      context: context,
      singleItems: singleItems,
    );
    if (pick == null || !mounted) return;

    setState(() {
      final existingIndex = _bundleItems.indexWhere(
        (b) =>
            b.componentMenuId == pick.item.id &&
            b.componentVariantId == pick.variant?.id,
      );
      if (existingIndex >= 0) {
        final existing = _bundleItems[existingIndex];
        _bundleItems[existingIndex] = existing.copyWith(qty: existing.qty + 1);
      } else {
        _bundleItems.add(
          BundleGroupItem(
            id: _uuid.v4(),
            componentMenuId: pick.item.id,
            componentVariantId: pick.variant?.id,
            qty: 1,
            sortOrder: _bundleItems.length,
          ),
        );
      }

      // Auto-suggest/select free required add-ons (e.g. Level Gula / Level Pedas)
      // from the added component so cashiers don't have to type manual notes.
      for (final groupId in pick.item.modifierGroupIds) {
        final group = catalog.modifierGroupById(groupId);
        if (group != null &&
            group.isRequired &&
            group.options.every((o) => o.priceDelta == 0)) {
          _selectedModifierGroupIds.add(groupId);
        }
      }
    });
  }

  void _setDefaultVariant(int index) {
    setState(() {
      for (var i = 0; i < _variants.length; i++) {
        _variants[i].isDefault = i == index;
      }
    });
  }

  Future<void> _createCategoryInline() async {
    final created = await showCategoryFormSheet(context);
    if (created != null && mounted) {
      setState(() => _categoryId = created.id);
    }
  }

  Future<void> _createModifierGroupInline() async {
    final created = await Navigator.of(context).push<ModifierGroup>(
      MaterialPageRoute<ModifierGroup>(
        builder: (_) => const ModifierGroupFormPage(),
      ),
    );
    if (created != null && mounted) {
      setState(() => _selectedModifierGroupIds.add(created.id));
    }
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_isBundle && _categoryId == null) {
      RToast.show(
        context,
        message: 'Pilih atau bikin kategorinya dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }

    if (_isBundle && _bundleItems.isEmpty) {
      RToast.show(
        context,
        message: 'Tambah minimal 1 menu ke dalam paket dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }

    var parsedVariants = <MenuVariant>[];
    var basePrice =
        RupiahInputFormatter.tryParse(_basePriceController.text) ?? 0;

    if (!_isBundle && _hasVariants) {
      for (var i = 0; i < _variants.length; i++) {
        final draft = _variants[i];
        final vName = draft.nameController.text.trim();
        final vPrice =
            RupiahInputFormatter.tryParse(draft.priceController.text) ?? -1;
        if (vName.isEmpty || vPrice < 0) {
          RToast.show(
            context,
            message: 'Lengkapi nama dan harga di semua varian dulu ya.',
            tone: RToastTone.warning,
          );
          return;
        }
        parsedVariants.add(
          MenuVariant(
            id: draft.id,
            name: vName,
            price: vPrice,
            isDefault: draft.isDefault,
            sortOrder: i,
          ),
        );
      }
      basePrice = parsedVariants.first.price;
      for (final v in parsedVariants) {
        if (v.isDefault) {
          basePrice = v.price;
          break;
        }
      }
    }

    final bundleGroups = _isBundle
        ? [
            BundleGroup(
              id: (_isEditing && widget.item!.bundleGroups.isNotEmpty)
                  ? widget.item!.bundleGroups.first.id
                  : _uuid.v4(),
              name: 'Isi Paket',
              selectionMode: BundleSelectionMode.fixed,
              items: [
                for (var i = 0; i < _bundleItems.length; i++)
                  _bundleItems[i].copyWith(sortOrder: i),
              ],
            ),
          ]
        : const <BundleGroup>[];

    final item = MenuItem(
      id: widget.item?.id ?? '',
      categoryId: _isBundle ? null : _categoryId,
      itemType: _itemType,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      basePrice: basePrice,
      hasMockPhoto: _hasMockPhoto,
      monogramTone: _monogramTone,
      isAvailable: _isAvailable,
      trackStock: _isBundle ? false : _trackStock,
      sortOrder: widget.item?.sortOrder ?? 0,
      variants: parsedVariants,
      modifierGroupIds: _selectedModifierGroupIds.toList(),
      bundleGroups: bundleGroups,
    );

    ref.read(catalogMockProvider.notifier).saveMenuItem(item);
    Navigator.of(context).pop(true);
    RToast.show(
      context,
      message: _isEditing
          ? 'Sip, menu "${item.name}" udah diperbarui!'
          : 'Sip, menu "${item.name}" siap dijual!',
      tone: RToastTone.success,
    );
  }

  Future<void> _handleDelete() async {
    final target = widget.item;
    if (target == null) return;

    final blockingBundles = ref
        .read(catalogMockProvider)
        .bundlesUsingMenuItem(target.id);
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
          'Menu "${target.name}" bakal dihapus dari kasir. Tenang, catatan penjualan lama tetap aman kok.',
      confirmLabel: 'Hapus Menu',
      tone: RConfirmDialogTone.danger,
    );
    if (!confirmed || !mounted) return;

    ref.read(catalogMockProvider.notifier).deleteMenuItem(target.id);
    Navigator.of(context).pop();
    RToast.show(
      context,
      message: 'Oke, menu "${target.name}" udah dihapus.',
      tone: RToastTone.success,
    );
  }

  Color _toneSwatchColor(MenuMonogramTone tone, bool isDark) {
    return switch (tone) {
      MenuMonogramTone.terracotta =>
        isDark ? AppColors.brandPrimaryDark : AppColors.brandPrimary,
      MenuMonogramTone.espresso =>
        isDark ? const Color(0xFFD6CFC4) : AppColors.espressoCharcoal,
      MenuMonogramTone.emerald =>
        isDark ? const Color(0xFF34D399) : AppColors.paidEmerald,
      MenuMonogramTone.amber =>
        isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber,
      MenuMonogramTone.cobalt =>
        isDark ? const Color(0xFF60A5FA) : AppColors.dineInCobalt,
      MenuMonogramTone.teal =>
        isDark ? const Color(0xFF2DD4BF) : AppColors.takeawayTeal,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    final catalog = ref.watch(catalogMockProvider);
    final categories = [...catalog.categories]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final modifierGroups = [...catalog.modifierGroups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final distinctVariantNames = catalog.distinctVariantNames;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? 'Edit Menu'
              : (_isDuplicating ? 'Duplikat Menu' : 'Tambah Menu'),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              key: const ValueKey('menu_form_delete_button'),
              tooltip: 'Hapus menu',
              onPressed: _handleDelete,
              icon: Icon(LucideIcons.trash2, color: colorScheme.error),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(PosTokens.screenPadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RSegmentedControl<MenuItemType>(
                          key: const ValueKey('menu_form_type_segmented'),
                          enabled: !_isEditing && !_isDuplicating,
                          selected: _itemType,
                          segments: const [
                            RSegment(
                              value: MenuItemType.single,
                              label: 'Menu Satuan',
                              icon: LucideIcons.utensils,
                            ),
                            RSegment(
                              value: MenuItemType.bundle,
                              label: 'Menu Paket',
                              icon: LucideIcons.package,
                            ),
                          ],
                          onChanged: (next) {
                            setState(() {
                              _itemType = next;
                              if (next == MenuItemType.single &&
                                  _categoryId == null &&
                                  categories.isNotEmpty) {
                                _categoryId = categories.first.id;
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 16),

                        // ---------------------------------------------------------
                        // 1. Foto Opsional & Identitas Menu
                        // ---------------------------------------------------------
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _FormSectionHeader(
                                  icon: LucideIcons.utensilsCrossed,
                                  title: 'DETAIL MENU',
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    MenuThumbnail(
                                      name: _nameController.text.isEmpty
                                          ? 'MN'
                                          : _nameController.text,
                                      tone: _monogramTone,
                                      hasMockPhoto: _hasMockPhoto,
                                      size: 68,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              RButton(
                                                label: _hasMockPhoto
                                                    ? 'Ganti Foto'
                                                    : 'Tambah Foto',
                                                variant:
                                                    RButtonVariant.outlined,
                                                size: RButtonSize.small,
                                                isFullWidth: false,
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      colorScheme.primary,
                                                  side: BorderSide(
                                                    color: colorScheme.primary
                                                        .withValues(
                                                          alpha: 0.45,
                                                        ),
                                                  ),
                                                ),
                                                leading: const Icon(
                                                  LucideIcons.camera,
                                                  size: 15,
                                                ),
                                                onPressed: () {
                                                  setState(
                                                    () => _hasMockPhoto = true,
                                                  );
                                                },
                                              ),
                                              if (_hasMockPhoto)
                                                RButton(
                                                  label: 'Hapus Foto',
                                                  variant:
                                                      RButtonVariant.outlined,
                                                  size: RButtonSize.small,
                                                  isFullWidth: false,
                                                  onPressed: () {
                                                    setState(
                                                      () =>
                                                          _hasMockPhoto = false,
                                                    );
                                                  },
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            children: [
                                              for (final tone
                                                  in MenuMonogramTone.values)
                                                GestureDetector(
                                                  onTap: () => setState(
                                                    () => _monogramTone = tone,
                                                  ),
                                                  child: Container(
                                                    width: 24,
                                                    height: 24,
                                                    decoration: BoxDecoration(
                                                      color: _toneSwatchColor(
                                                        tone,
                                                        isDark,
                                                      ),
                                                      shape: BoxShape.circle,
                                                      border:
                                                          _monogramTone == tone
                                                          ? Border.all(
                                                              color: colorScheme
                                                                  .onSurface,
                                                              width: 2.2,
                                                            )
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                RTextField(
                                  key: const ValueKey('menu_form_name_field'),
                                  controller: _nameController,
                                  label: _isBundle ? 'Nama Paket' : 'Nama Menu',
                                  hint: _isBundle
                                      ? 'Misal: Paket Ngopi Santai'
                                      : 'Misal: Kopi Susu Gula Aren',
                                  isRequired: true,
                                  textCapitalization: TextCapitalization.words,
                                  onChanged: (_) => setState(() {}),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return _isBundle
                                          ? 'Nama paketnya diisi dulu ya.'
                                          : 'Nama menunya diisi dulu ya.';
                                    }
                                    return null;
                                  },
                                ),
                                if (!_isBundle) ...[
                                  const SizedBox(height: 14),
                                  RSelectField<String>(
                                    key: const ValueKey(
                                      'menu_form_category_field',
                                    ),
                                    label: 'Kategori',
                                    isRequired: true,
                                    value: _categoryId,
                                    options: [
                                      for (final cat in categories)
                                        RSelectOption(
                                          value: cat.id,
                                          label: cat.name,
                                        ),
                                    ],
                                    onChanged: (val) =>
                                        setState(() => _categoryId = val),
                                  ),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: RButton(
                                        label: '+ Buat Kategori Baru',
                                        variant: RButtonVariant.text,
                                        size: RButtonSize.small,
                                        isFullWidth: false,
                                        onPressed: _createCategoryInline,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                RTextField(
                                  controller: _descriptionController,
                                  label: _isBundle
                                      ? 'Catatan Paket'
                                      : 'Catatan Menu',
                                  hint: _isBundle
                                      ? 'Opsional — misal: Paket hemat ngopi pagi'
                                      : 'Opsional — misal: Kopi susu creamy gula aren',
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ---------------------------------------------------------
                        // 2. Harga & Varian / Harga & Isi Paket
                        // ---------------------------------------------------------
                        if (_isBundle)
                          _BundleSectionCard(
                            catalog: catalog,
                            priceController: _basePriceController,
                            bundleItems: _bundleItems,
                            onPriceChanged: () => setState(() {}),
                            onAddComponent: () => _pickBundleComponent(catalog),
                            onUpdateQty: (index, nextQty) {
                              setState(() {
                                if (nextQty <= 0) {
                                  _bundleItems.removeAt(index);
                                } else {
                                  _bundleItems[index] = _bundleItems[index]
                                      .copyWith(qty: nextQty);
                                }
                              });
                            },
                          )
                        else
                          RepaintBoundary(
                            child: RCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const _FormSectionHeader(
                                    icon: LucideIcons.tags,
                                    title: 'HARGA & VARIAN',
                                  ),
                                  const SizedBox(height: 8),
                                  RSwitch(
                                    key: const ValueKey(
                                      'menu_form_has_variants_switch',
                                    ),
                                    value: _hasVariants,
                                    label: 'Menu ini punya varian?',
                                    subtitle: 'Misal Hot/Ice atau Regular/Large yang harganya beda.',
                                    onChanged: (next) =>
                                        setState(() => _hasVariants = next),
                                  ),
                                  const SizedBox(height: 12),
                                  if (!_hasVariants)
                                    RTextField(
                                      key: const ValueKey(
                                        'menu_form_base_price_field',
                                      ),
                                      controller: _basePriceController,
                                      label: 'Harga Jual',
                                      hint: 'Misal: 18.000',
                                      isRequired: true,
                                      keyboardType: TextInputType.number,
                                      prefixIcon: Text(
                                        'Rp',
                                        style: textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      style: textTheme.bodyLarge?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      inputFormatters: const [
                                        RupiahInputFormatter(),
                                      ],
                                      validator: (val) {
                                        if (_isBundle || _hasVariants) {
                                          return null;
                                        }
                                        final parsed =
                                            RupiahInputFormatter.tryParse(
                                              val ?? '',
                                            );
                                        if (parsed == null || parsed <= 0) {
                                          return 'Masukin harga lebih dari Rp 0 ya.';
                                        }
                                        return null;
                                      },
                                    )
                                  else ...[
                                    Text(
                                      'Preset Cepat Varian',
                                      style: textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 0,
                                      children: [
                                        for (final preset in const [
                                          ('+ Hot / Ice', ['Hot', 'Ice']),
                                          (
                                            '+ Regular / Large',
                                            ['Regular', 'Large'],
                                          ),
                                          ('+ S / M / L', ['S', 'M', 'L']),
                                          (
                                            '+ Biasa / Jumbo',
                                            ['Biasa', 'Jumbo'],
                                          ),
                                        ])
                                          RBadge(
                                            label: preset.$1,
                                            tone: RBadgeTone.primary,
                                            variant: RBadgeVariant.outlined,
                                            size: RBadgeSize.small,
                                            backgroundColor:
                                                colorScheme.surface,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            onTap: () =>
                                                _applyVariantPreset(preset.$2),
                                          ),
                                      ],
                                    ),
                                    if (distinctVariantNames.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        'Sering dipakai:',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 0,
                                        children: [
                                          for (final vName
                                              in distinctVariantNames.take(6))
                                            RBadge(
                                              label: vName,
                                              tone: RBadgeTone.neutral,
                                              variant: RBadgeVariant.tonal,
                                              size: RBadgeSize.small,
                                              backgroundColor: isDark
                                                  ? colorScheme.surfaceContainer
                                                  : colorScheme
                                                        .surfaceContainerLow,
                                              foregroundColor:
                                                  colorScheme.onSurfaceVariant,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 5,
                                                  ),
                                              onTap: () =>
                                                  _applyVariantPreset([vName]),
                                            ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    for (
                                      var i = 0;
                                      i < _variants.length;
                                      i++
                                    ) ...[
                                      _VariantDraftRow(
                                        key: ValueKey(
                                          'variant_draft_${_variants[i].id}',
                                        ),
                                        index: i,
                                        draft: _variants[i],
                                        onSetDefault: () =>
                                            _setDefaultVariant(i),
                                        onRemove: () => _removeVariantRow(i),
                                      ),
                                      if (i < _variants.length - 1)
                                        const SizedBox(height: 10),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: RButton(
                                            variant: RButtonVariant.outlined,
                                            size: RButtonSize.small,
                                            style: OutlinedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                  ),
                                              foregroundColor:
                                                  colorScheme.primary,
                                              side: BorderSide(
                                                color: colorScheme.primary
                                                    .withValues(alpha: 0.45),
                                              ),
                                            ),
                                            onPressed: _addVariantRow,
                                            child: const FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '+ Tambah Varian',
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: RButton(
                                            key: const ValueKey(
                                              'variant_combination_button',
                                            ),
                                            leading: const Icon(
                                              LucideIcons.grid2x2,
                                              size: 16,
                                            ),
                                            variant: RButtonVariant.accent,
                                            size: RButtonSize.small,
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                  ),
                                            ),
                                            onPressed:
                                                _openVariantCombinationSheet,
                                            child: const FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Kombinasi Varian',
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),

                        // ---------------------------------------------------------
                        // 3. Master Add-On Terpasang
                        // ---------------------------------------------------------
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _FormSectionHeader(
                                  icon: LucideIcons.slidersHorizontal,
                                  title: 'PILIHAN ADD-ON',
                                  trailing: Tooltip(
                                    message: 'Tambah Grup Add-On',
                                    child: Material(
                                      color: isDark
                                          ? colorScheme.surfaceContainer
                                          : colorScheme.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(10),
                                      child: InkWell(
                                        key: const ValueKey(
                                          'menu_form_add_modifier_group_button',
                                        ),
                                        onTap: _createModifierGroupInline,
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          width: 32,
                                          height: 32,
                                          child: Icon(
                                            LucideIcons.plus,
                                            size: 18,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (modifierGroups.isEmpty)
                                  Text(
                                    'Belum ada pilihan add-on nih. Tap tombol "+" di kanan atas buat bikin ya.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                else
                                  for (final group in modifierGroups)
                                    RCheckbox(
                                      value: _selectedModifierGroupIds.contains(
                                        group.id,
                                      ),
                                      label: group.name,
                                      subtitle:
                                          '${group.selectionMode == ModifierSelectionMode.single ? "Pilih 1" : "Pilih Banyak"} • ${group.isRequired ? "Wajib" : "Opsional"} • ${group.options.map((o) => o.name).join(", ")}',
                                      onChanged: (checked) {
                                        setState(() {
                                          if (checked == true) {
                                            _selectedModifierGroupIds.add(
                                              group.id,
                                            );
                                          } else {
                                            _selectedModifierGroupIds.remove(
                                              group.id,
                                            );
                                          }
                                        });
                                      },
                                    ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ---------------------------------------------------------
                        // 4. Ketersediaan & Stok
                        // ---------------------------------------------------------
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _FormSectionHeader(
                                  icon: LucideIcons.packageCheck,
                                  title: 'STATUS & STOK MENU',
                                ),
                                const SizedBox(height: 8),
                                RSwitch(
                                  value: _isAvailable,
                                  label: 'Siap dijual sekarang',
                                  subtitle: 'Kalau dimatiin, menu tampil pakai label "Habis" di kasir.',
                                  onChanged: (next) =>
                                      setState(() => _isAvailable = next),
                                ),
                                const SizedBox(height: 10),
                                Divider(
                                  height: 1,
                                  color: colorScheme.outlineVariant.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (_isBundle)
                                  Text(
                                    'Stok paket otomatis mengikuti ketersediaan menu isinya.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                else
                                  Row(
                                    children: [
                                      Expanded(
                                        child: RSwitch(
                                          value: _trackStock,
                                          label: 'Pantau Stok Menu',
                                          subtitle: 'Catat stok keluar-masuk otomatis pas transaksi.',
                                          onChanged: (next) => setState(
                                            () => _trackStock = next,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const RBadge(
                                        label: 'Segera',
                                        tone: RBadgeTone.neutral,
                                        size: RBadgeSize.small,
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
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(PosTokens.screenPadding),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: RButton(
                    key: const ValueKey('menu_form_save_button'),
                    label: _isEditing ? 'Simpan Perubahan' : 'Simpan Menu',
                    size: RButtonSize.large,
                    onPressed: _handleSave,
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

class _VariantDraftRow extends StatelessWidget {
  const _VariantDraftRow({
    required this.index,
    required this.draft,
    required this.onSetDefault,
    required this.onRemove,
    super.key,
  });

  final int index;
  final _VariantDraft draft;
  final VoidCallback onSetDefault;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardSurface = isDark
        ? colorScheme.surfaceContainer
        : colorScheme.surfaceContainerLowest;
    final cardShadows = [
      BoxShadow(
        color: (isDark ? Colors.black : AppColors.espressoCharcoal).withValues(
          alpha: isDark ? 0.22 : 0.05,
        ),
        blurRadius: 10,
        offset: const Offset(0, 2),
      ),
    ];

    return RCard(
      variant: RCardVariant.elevated,
      backgroundColor: cardSurface,
      borderRadius: PosTokens.controlRadiusLarge,
      borderSide: BorderSide(
        color: colorScheme.outlineVariant.withValues(
          alpha: isDark ? 0.28 : 0.35,
        ),
      ),
      shadows: cardShadows,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              RBadge(
                label: '#${index + 1}',
                tone: RBadgeTone.primary,
                variant: RBadgeVariant.solid,
                size: RBadgeSize.small,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
              const Spacer(),
              RBadge(
                label: draft.isDefault ? 'Pilihan Awal' : 'Pilih Duluan',
                tone: draft.isDefault ? RBadgeTone.primary : RBadgeTone.neutral,
                variant: draft.isDefault
                    ? RBadgeVariant.solid
                    : RBadgeVariant.outlined,
                size: RBadgeSize.small,
                backgroundColor: draft.isDefault ? null : cardSurface,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                borderColor: draft.isDefault
                    ? null
                    : colorScheme.outlineVariant.withValues(alpha: 0.75),
                leading: draft.isDefault
                    ? const Icon(LucideIcons.check, size: 12)
                    : null,
                onTap: onSetDefault,
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Hapus varian',
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: RTextField(
                  key: ValueKey('variant_name_field_$index'),
                  controller: draft.nameController,
                  label: 'Nama Varian',
                  hint: 'Misal: Ice',
                  size: RTextFieldSize.small,
                  textCapitalization: TextCapitalization.words,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: RTextField(
                  key: ValueKey('variant_price_field_$index'),
                  controller: draft.priceController,
                  label: 'Harga (Rp)',
                  hint: '15.000',
                  size: RTextFieldSize.small,
                  keyboardType: TextInputType.number,
                  style: textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  inputFormatters: const [RupiahInputFormatter()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BundleSectionCard extends StatelessWidget {
  const _BundleSectionCard({
    required this.catalog,
    required this.priceController,
    required this.bundleItems,
    required this.onPriceChanged,
    required this.onAddComponent,
    required this.onUpdateQty,
  });

  final CatalogMockState catalog;
  final TextEditingController priceController;
  final List<BundleGroupItem> bundleItems;
  final VoidCallback onPriceChanged;
  final VoidCallback onAddComponent;
  final void Function(int index, int nextQty) onUpdateQty;

  int _resolveUnitNormalPrice(BundleGroupItem groupItem) {
    final comp = catalog.itemById(groupItem.componentMenuId);
    if (comp == null) return 0;
    if (groupItem.componentVariantId != null) {
      for (final v in comp.variants) {
        if (v.id == groupItem.componentVariantId) return v.price;
      }
    }
    return comp.basePrice;
  }

  String _resolveLabel(BundleGroupItem groupItem) {
    final comp = catalog.itemById(groupItem.componentMenuId);
    if (comp == null) return 'Menu terhapus';
    if (groupItem.componentVariantId != null) {
      for (final v in comp.variants) {
        if (v.id == groupItem.componentVariantId) {
          return '${comp.name} • ${v.name}';
        }
      }
    }
    return comp.name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    var normalTotal = 0;
    for (final item in bundleItems) {
      normalTotal += _resolveUnitNormalPrice(item) * item.qty;
    }
    final enteredPrice =
        RupiahInputFormatter.tryParse(priceController.text) ?? 0;
    final isOverPriced =
        bundleItems.isNotEmpty && normalTotal > 0 && enteredPrice > normalTotal;
    final savings = normalTotal - enteredPrice;
    final savingsPct = normalTotal > 0
        ? ((savings * 100) / normalTotal).round()
        : 0;
    final savingsAccent = isDark
        ? const Color(0xFF34D399)
        : AppColors.paidEmerald;
    final warningAccent = isDark
        ? const Color(0xFFFBBF24)
        : AppColors.openBillAmber;

    return RepaintBoundary(
      child: RCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _FormSectionHeader(
              icon: LucideIcons.package,
              title: 'HARGA & ISI PAKET',
            ),
            const SizedBox(height: 12),
            RTextField(
              key: const ValueKey('menu_form_bundle_price_field'),
              controller: priceController,
              label: 'Harga Paket',
              hint: 'Misal: 29.000',
              isRequired: true,
              keyboardType: TextInputType.number,
              prefixIcon: Text(
                'Rp',
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              style: textTheme.bodyLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              inputFormatters: const [RupiahInputFormatter()],
              onChanged: (_) => onPriceChanged(),
              validator: (val) {
                final parsed = RupiahInputFormatter.tryParse(val ?? '');
                if (parsed == null || parsed <= 0) {
                  return 'Masukin harga paket lebih dari Rp 0 ya.';
                }
                return null;
              },
            ),
            if (bundleItems.isNotEmpty && normalTotal > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: (isOverPriced ? warningAccent : savingsAccent)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(
                    PosTokens.controlRadiusSmall,
                  ),
                ),
                child: Text(
                  isOverPriced
                      ? 'Eh, harga paket lebih tinggi dari total satuan ${RMoneyText.formatRupiah(normalTotal)} nih, yakin?'
                      : (enteredPrice > 0
                            ? 'Total harga satuan: ${RMoneyText.formatRupiah(normalTotal)} • Hemat ${RMoneyText.formatRupiah(savings)} ($savingsPct%)'
                            : 'Total harga satuan: ${RMoneyText.formatRupiah(normalTotal)}'),
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isOverPriced ? warningAccent : savingsAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Isi Paket (${bundleItems.length})',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            if (bundleItems.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Belum ada menu di paket ini. Tap tombol di bawah buat pilih ya.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (var i = 0; i < bundleItems.length; i++) ...[
                RCard(
                  key: ValueKey('bundle_component_row_${bundleItems[i].id}'),
                  variant: RCardVariant.elevated,
                  backgroundColor: isDark
                      ? colorScheme.surfaceContainer
                      : colorScheme.surfaceContainerLowest,
                  borderRadius: PosTokens.controlRadiusLarge,
                  borderSide: BorderSide(
                    color: colorScheme.outlineVariant.withValues(
                      alpha: isDark ? 0.28 : 0.35,
                    ),
                  ),
                  shadows: [
                    BoxShadow(
                      color:
                          (isDark ? Colors.black : AppColors.espressoCharcoal)
                              .withValues(alpha: isDark ? 0.22 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _resolveLabel(bundleItems[i]),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            RMoneyText(
                              _resolveUnitNormalPrice(bundleItems[i]),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      RQuantityStepper(
                        quantity: bundleItems[i].qty,
                        min: 0,
                        max: 99,
                        showTrashAtMin: true,
                        onChanged: (next) => onUpdateQty(i, next),
                      ),
                    ],
                  ),
                ),
                if (i < bundleItems.length - 1) const SizedBox(height: 8),
              ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: RButton(
                key: const ValueKey('bundle_add_component_button'),
                label: '+ Tambah Isi Paket',
                variant: RButtonVariant.outlined,
                size: RButtonSize.small,
                isFullWidth: false,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.45),
                  ),
                ),
                onPressed: onAddComponent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSectionHeader extends StatelessWidget {
  const _FormSectionHeader({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 15, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
