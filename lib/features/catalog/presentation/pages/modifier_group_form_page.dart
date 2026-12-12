import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/modifier_group.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_segmented_control.dart';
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
              text: opt.priceDelta > 0 ? opt.priceDelta.toString() : '',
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
        message: 'Minimal harus ada 1 opsi di grup ini ya.',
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
      final priceDelta = int.tryParse(draft.priceController.text.trim()) ?? 0;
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
        message: 'Isi minimal 1 nama opsi add-on dulu ya.',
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
                                  'ATURAN PILIHAN',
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
                                  'Mode Pilihan Kasir',
                                  style: textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                RSegmentedControl<ModifierSelectionMode>(
                                  segments: const [
                                    RSegment(
                                      value: ModifierSelectionMode.single,
                                      label: 'Pilih 1',
                                      icon: LucideIcons.circleDot,
                                    ),
                                    RSegment(
                                      value: ModifierSelectionMode.multiple,
                                      label: 'Pilih Banyak',
                                      icon: LucideIcons.checkSquare,
                                    ),
                                  ],
                                  selected: _selectionMode,
                                  onChanged: (mode) =>
                                      setState(() => _selectionMode = mode),
                                ),
                                const SizedBox(height: 12),
                                RSwitch(
                                  value: _isRequired,
                                  label: 'Wajib Dipilih Kasir',
                                  subtitle: 'Kasir harus pilih dulu sebelum masuk keranjang.',
                                  onChanged: (next) =>
                                      setState(() => _isRequired = next),
                                ),
                                if (!isSingle) ...[
                                  const SizedBox(height: 12),
                                  RTextField(
                                    controller: _maxSelectionsController,
                                    label: 'Batas Maksimal Pilihan (Opsional)',
                                    hint: 'Kosongkan jika bebas pilih semua',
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'DAFTAR OPSI (${_options.length})',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    RButton(
                                      label: '+ Tambah Opsi',
                                      variant: RButtonVariant.tonal,
                                      size: RButtonSize.small,
                                      isFullWidth: false,
                                      onPressed: _addOptionRow,
                                    ),
                                  ],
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
                  'Opsi ${index + 1}',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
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
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Hapus opsi',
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
                  key: ValueKey('option_name_field_$index'),
                  controller: draft.nameController,
                  hint: 'Nama opsi (misal: Keju)',
                  size: RTextFieldSize.small,
                  textCapitalization: TextCapitalization.words,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Wajib diisi';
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
                  hint: '+Rp 0',
                  size: RTextFieldSize.small,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
