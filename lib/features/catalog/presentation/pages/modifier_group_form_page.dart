import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/utils/rupiah_input_formatter.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

const _uuid = Uuid();

class _OptionDraft {
  _OptionDraft({
    required this.id,
    required this.nameController,
    required this.priceController,
    required this.isAvailable,
  });

  final String id;
  final TextEditingController nameController;
  final TextEditingController priceController;
  bool isAvailable;

  void dispose() {
    nameController.dispose();
    priceController.dispose();
  }
}

/// Form page for creating or editing a reusable Master [ModifierGroup] and its
/// [ModifierOption] rows.
class ModifierGroupFormPage extends ConsumerStatefulWidget {
  const ModifierGroupFormPage({this.group, super.key});

  final ModifierGroup? group;

  @override
  ConsumerState<ModifierGroupFormPage> createState() =>
      _ModifierGroupFormPageState();
}

class _ModifierGroupFormPageState extends ConsumerState<ModifierGroupFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _maxSelectionsController;
  late ModifierSelectionMode _selectionMode;
  late bool _isRequired;
  late final List<_OptionDraft> _options;

  bool get _isEditing => widget.group != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.group;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _maxSelectionsController = TextEditingController(
      text: existing?.maxSelections?.toString() ?? '',
    );
    _selectionMode = existing?.selectionMode ?? ModifierSelectionMode.multiple;
    _isRequired = existing?.isRequired ?? false;

    if (existing != null && existing.options.isNotEmpty) {
      _options = [
        for (final opt in existing.options)
          _OptionDraft(
            id: opt.id,
            nameController: TextEditingController(text: opt.name),
            priceController: TextEditingController(
              text: opt.priceDelta > 0
                  ? RupiahInputFormatter.formatAmount(opt.priceDelta)
                  : '',
            ),
            isAvailable: opt.isAvailable,
          ),
      ];
    } else {
      _options = [_createEmptyDraft()];
    }
  }

  _OptionDraft _createEmptyDraft() {
    return _OptionDraft(
      id: _uuid.v4(),
      nameController: TextEditingController(),
      priceController: TextEditingController(),
      isAvailable: true,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _maxSelectionsController.dispose();
    for (final opt in _options) {
      opt.dispose();
    }
    super.dispose();
  }

  void _addOptionRow() {
    setState(() {
      _options.add(_createEmptyDraft());
    });
  }

  void _removeOptionRow(int index) {
    if (_options.length <= 1) {
      RToast.show(
        context,
        message: 'Minimal harus ada 1 pilihan di grup ini ya.',
        tone: RToastTone.warning,
      );
      return;
    }
    setState(() {
      final removed = _options.removeAt(index);
      removed.dispose();
    });
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedOptions = <ModifierOption>[];
    for (var i = 0; i < _options.length; i++) {
      final draft = _options[i];
      final optName = draft.nameController.text.trim();
      if (optName.isEmpty) continue;
      final priceDelta = RupiahInputFormatter.parseOrZero(
        draft.priceController.text,
      );
      parsedOptions.add(
        ModifierOption(
          id: draft.id,
          name: optName,
          priceDelta: priceDelta,
          isAvailable: draft.isAvailable,
          sortOrder: i,
        ),
      );
    }

    if (parsedOptions.isEmpty) {
      RToast.show(
        context,
        message: 'Isi minimal 1 nama pilihan dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }

    final isSingle = _selectionMode == ModifierSelectionMode.single;
    final parsedMax = isSingle
        ? 1
        : int.tryParse(_maxSelectionsController.text.trim());

    final group = ModifierGroup(
      id: widget.group?.id ?? '',
      name: _nameController.text.trim(),
      selectionMode: _selectionMode,
      isRequired: _isRequired,
      minSelections: _isRequired ? 1 : 0,
      maxSelections: parsedMax != null && parsedMax > 0 ? parsedMax : null,
      sortOrder: widget.group?.sortOrder ?? 0,
      options: parsedOptions,
    );

    final saved = ref
        .read(catalogMockProvider.notifier)
        .saveModifierGroup(group);
    Navigator.of(context).pop(saved);
    RToast.show(
      context,
      message: _isEditing
          ? 'Sip, grup "${saved.name}" udah diperbarui!'
          : 'Sip, grup "${saved.name}" siap dipakai!',
      tone: RToastTone.success,
    );
  }

  Future<void> _handleDelete() async {
    final target = widget.group;
    if (target == null) return;

    final attachedCount = ref
        .read(catalogMockProvider)
        .itemCountForModifierGroup(target.id);
    final confirmed = await RConfirmDialog.show(
      context,
      title: 'Hapus Grup Add-On?',
      message: attachedCount > 0
          ? 'Grup "${target.name}" lagi dipakai $attachedCount menu. Kalau dihapus, otomatis kelepas dari menu-menu itu ya.'
          : 'Grup "${target.name}" bakal dihapus dari Master Add-On.',
      confirmLabel: 'Hapus',
      tone: RConfirmDialogTone.danger,
    );
    if (!confirmed || !mounted) return;

    ref.read(catalogMockProvider.notifier).deleteModifierGroup(target.id);
    Navigator.of(context).pop();
    RToast.show(
      context,
      message: 'Oke, grup "${target.name}" udah dihapus.',
      tone: RToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isSingle = _selectionMode == ModifierSelectionMode.single;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Grup Add-On' : 'Tambah Grup Add-On'),
        actions: [
          if (_isEditing)
            IconButton(
              key: const ValueKey('modifier_group_delete_button'),
              tooltip: 'Hapus grup add-on',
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
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'INFO & ATURAN ADD-ON',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                RTextField(
                                  key: const ValueKey(
                                    'modifier_group_name_field',
                                  ),
                                  controller: _nameController,
                                  label: 'Nama Grup Add-On',
                                  hint: 'Misal: Level Gula, Ekstra Topping',
                                  isRequired: true,
                                  textCapitalization: TextCapitalization.words,
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Nama grupnya diisi dulu ya.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Cara Pilih di Kasir',
                                  style: textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SelectionModeCard(
                                        key: const ValueKey(
                                          'modifier_mode_single',
                                        ),
                                        icon: LucideIcons.circleDot,
                                        title: 'Pilih 1',
                                        subtitle: 'Misal: Level Gula',
                                        selected: isSingle,
                                        onTap: () => setState(
                                          () => _selectionMode =
                                              ModifierSelectionMode.single,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _SelectionModeCard(
                                        key: const ValueKey(
                                          'modifier_mode_multiple',
                                        ),
                                        icon: LucideIcons.checkSquare,
                                        title: 'Pilih Banyak',
                                        subtitle: 'Misal: Topping',
                                        selected: !isSingle,
                                        onTap: () => setState(
                                          () => _selectionMode =
                                              ModifierSelectionMode.multiple,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                RSwitch(
                                  value: _isRequired,
                                  label: 'Wajib dipilih?',
                                  subtitle: 'Pembeli harus pilih dulu sebelum masuk keranjang.',
                                  onChanged: (next) =>
                                      setState(() => _isRequired = next),
                                ),
                                if (!isSingle) ...[
                                  const SizedBox(height: 12),
                                  RTextField(
                                    controller: _maxSelectionsController,
                                    label: 'Maksimal Boleh Pilih',
                                    hint:
                                        'Kosongin aja kalau bebas pilih semua',
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        RepaintBoundary(
                          child: RCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'DAFTAR PILIHAN (${_options.length})',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                for (var i = 0; i < _options.length; i++) ...[
                                  _OptionDraftRow(
                                    key: ValueKey(
                                      'option_draft_${_options[i].id}',
                                    ),
                                    index: i,
                                    draft: _options[i],
                                    onToggleAvailable: (next) => setState(
                                      () => _options[i].isAvailable = next,
                                    ),
                                    onRemove: () => _removeOptionRow(i),
                                  ),
                                  if (i < _options.length - 1)
                                    const SizedBox(height: 12),
                                ],
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: RButton(
                                    key: const ValueKey(
                                      'modifier_add_option_button',
                                    ),
                                    label: '+ Tambah Pilihan',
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
                                    onPressed: _addOptionRow,
                                  ),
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
                    key: const ValueKey('modifier_group_save_button'),
                    label: _isEditing
                        ? 'Simpan Perubahan'
                        : 'Simpan Grup Add-On',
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

class _OptionDraftRow extends StatelessWidget {
  const _OptionDraftRow({
    required this.index,
    required this.draft,
    required this.onToggleAvailable,
    required this.onRemove,
    super.key,
  });

  final int index;
  final _OptionDraft draft;
  final ValueChanged<bool> onToggleAvailable;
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
              Text(
                draft.isAvailable ? 'Tersedia' : 'Habis',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              RSwitch(
                value: draft.isAvailable,
                size: RSwitchSize.small,
                onChanged: onToggleAvailable,
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Hapus pilihan',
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
                  key: ValueKey('option_name_field_$index'),
                  controller: draft.nameController,
                  label: 'Nama',
                  hint: 'Misal: Keju, Less Sugar',
                  size: RTextFieldSize.small,
                  textCapitalization: TextCapitalization.words,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Isi dulu ya';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: RTextField(
                  key: ValueKey('option_price_field_$index'),
                  controller: draft.priceController,
                  label: 'Tambah Harga (Rp)',
                  hint: '0 = gratis',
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

class _SelectionModeCard extends StatelessWidget {
  const _SelectionModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = selected
        ? colorScheme.primaryContainer
        : (isDark
              ? colorScheme.surfaceContainer
              : colorScheme.surfaceContainerLow);
    final borderColor = selected
        ? colorScheme.primary
        : colorScheme.outlineVariant.withValues(alpha: 0.55);
    final titleColor = selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final subtitleColor = selected
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.84)
        : colorScheme.onSurfaceVariant;
    final radius = BorderRadius.circular(PosTokens.controlRadiusLarge);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: radius,
              border: Border.all(
                color: borderColor,
                width: selected ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        size: 15,
                        color: selected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      selected ? LucideIcons.circleCheck : LucideIcons.circle,
                      size: 16,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: subtitleColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
