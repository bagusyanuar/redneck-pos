import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/utils/rupiah_input_formatter.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_variant.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/modifier_group_form_page.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/category_form_sheet.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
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
  late bool _hasMockPhoto;
  late MenuMonogramTone _monogramTone;
  late bool _hasVariants;
  late bool _isAvailable;
  late bool _trackStock;
  late final List<_VariantDraft> _variants;
  late final Set<String> _selectedModifierGroupIds;

  bool get _isEditing => widget.item != null;
  bool get _isDuplicating => widget.duplicateFrom != null;

  @override
  void initState() {
    super.initState();
    final seed = widget.item ?? widget.duplicateFrom;
    final catalog = ref.read(catalogMockProvider);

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
      text: seed != null && !seed.hasVariants
          ? RupiahInputFormatter.formatAmount(seed.basePrice)
          : '',
    );

    _categoryId =
        seed?.categoryId ??
        (catalog.categories.isNotEmpty ? catalog.categories.first.id : null);
    _hasMockPhoto = seed?.hasMockPhoto ?? false;
    _monogramTone = seed?.monogramTone ?? MenuMonogramTone.terracotta;
    _hasVariants = seed?.hasVariants ?? false;
    _isAvailable = seed?.isAvailable ?? true;
    _trackStock = seed?.trackStock ?? false;
    _selectedModifierGroupIds = {...?seed?.modifierGroupIds};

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
        if (!existingNames.contains(name.toLowerCase())) {
          _variants.add(
            _createVariantDraft(name: name, isDefault: _variants.isEmpty),
          );
        }
      }
    });
  }

  void _addVariantRow() {
    setState(() {
      _variants.add(_createVariantDraft(isDefault: _variants.isEmpty));
    });
  }

  void _removeVariantRow(int index) {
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
    if (_categoryId == null) {
      RToast.show(
        context,
        message: 'Pilih atau bikin kategorinya dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }

    var parsedVariants = <MenuVariant>[];
    var basePrice =
        RupiahInputFormatter.tryParse(_basePriceController.text) ?? 0;

    if (_hasVariants) {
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

    final item = MenuItem(
      id: widget.item?.id ?? '',
      categoryId: _categoryId!,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      basePrice: basePrice,
      hasMockPhoto: _hasMockPhoto,
      monogramTone: _monogramTone,
      isAvailable: _isAvailable,
      trackStock: _trackStock,
      sortOrder: widget.item?.sortOrder ?? 0,
      variants: parsedVariants,
      modifierGroupIds: _selectedModifierGroupIds.toList(),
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
                        // ---------------------------------------------------------
                        // 1. Foto Opsional & Identitas Menu
                        // ---------------------------------------------------------
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'DETAIL MENU',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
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
                                  label: 'Nama Menu',
                                  hint: 'Misal: Kopi Susu Gula Aren',
                                  isRequired: true,
                                  textCapitalization: TextCapitalization.words,
                                  onChanged: (_) => setState(() {}),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Nama menunya diisi dulu ya.';
                                    }
                                    return null;
                                  },
                                ),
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
                                const SizedBox(height: 8),
                                RTextField(
                                  controller: _descriptionController,
                                  label: 'Catatan Menu',
                                  hint: 'Opsional — misal: Kopi susu creamy gula aren',
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ---------------------------------------------------------
                        // 2. Harga & Varian (One-to-Many per Menu)
                        // ---------------------------------------------------------
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'HARGA & VARIAN',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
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
                                      if (_hasVariants) return null;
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
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      RChip(
                                        label: '+ Hot / Ice',
                                        size: RChipSize.small,
                                        variant: RChipVariant.outlined,
                                        onTap: () => _applyVariantPreset(const [
                                          'Hot',
                                          'Ice',
                                        ]),
                                      ),
                                      RChip(
                                        label: '+ Regular / Large',
                                        size: RChipSize.small,
                                        variant: RChipVariant.outlined,
                                        onTap: () => _applyVariantPreset(const [
                                          'Regular',
                                          'Large',
                                        ]),
                                      ),
                                      RChip(
                                        label: '+ S / M / L',
                                        size: RChipSize.small,
                                        variant: RChipVariant.outlined,
                                        onTap: () => _applyVariantPreset(const [
                                          'S',
                                          'M',
                                          'L',
                                        ]),
                                      ),
                                      RChip(
                                        label: '+ Biasa / Jumbo',
                                        size: RChipSize.small,
                                        variant: RChipVariant.outlined,
                                        onTap: () => _applyVariantPreset(const [
                                          'Biasa',
                                          'Jumbo',
                                        ]),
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
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final vName
                                            in distinctVariantNames.take(6))
                                          RChip(
                                            label: vName,
                                            size: RChipSize.small,
                                            tone: RChipTone.neutral,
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
                                      onSetDefault: () => _setDefaultVariant(i),
                                      onRemove: () => _removeVariantRow(i),
                                    ),
                                    if (i < _variants.length - 1)
                                      const SizedBox(height: 10),
                                  ],
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: RButton(
                                      label: '+ Tambah Varian',
                                      variant: RButtonVariant.outlined,
                                      size: RButtonSize.small,
                                      isFullWidth: false,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: colorScheme.primary,
                                        side: BorderSide(
                                          color: colorScheme.primary.withValues(
                                            alpha: 0.45,
                                          ),
                                        ),
                                      ),
                                      onPressed: _addVariantRow,
                                    ),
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'PILIHAN ADD-ON',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    RButton(
                                      label: '+ Grup Baru',
                                      variant: RButtonVariant.text,
                                      size: RButtonSize.small,
                                      isFullWidth: false,
                                      onPressed: _createModifierGroupInline,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (modifierGroups.isEmpty)
                                  Text(
                                    'Belum ada pilihan add-on nih. Tap "+ Grup Baru" buat bikin ya.',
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
                                Text(
                                  'STATUS & STOK MENU',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: RSwitch(
                                        value: _trackStock,
                                        label: 'Pantau Stok Menu',
                                        subtitle: 'Catat stok keluar-masuk otomatis pas transaksi.',
                                        onChanged: (next) =>
                                            setState(() => _trackStock = next),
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return RCard(
      variant: RCardVariant.tonal,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Varian ${index + 1}',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              RChip(
                label: draft.isDefault ? 'Default' : 'Jadikan Default',
                size: RChipSize.small,
                selected: draft.isDefault,
                showCheckmark: draft.isDefault,
                onTap: onSetDefault,
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Hapus varian',
                onPressed: onRemove,
                icon: Icon(
                  LucideIcons.trash2,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
