import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_category.dart';
import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Opens a lightweight bottom sheet to create or edit a [MenuCategory].
Future<MenuCategory?> showCategoryFormSheet(
  BuildContext context, {
  MenuCategory? category,
}) {
  return RBottomSheet.show<MenuCategory>(
    context: context,
    builder: (_) => CategoryFormSheet(category: category),
  );
}

/// Bottom sheet form for creating, editing, or safely deleting a [MenuCategory].
class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({this.category, super.key});

  final MenuCategory? category;

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late bool _isActive;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _isActive = widget.category?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final saved = ref
        .read(catalogMockProvider.notifier)
        .saveCategory(
          id: widget.category?.id,
          name: _nameController.text,
          isActive: _isActive,
        );
    Navigator.of(context).pop(saved);
  }

  Future<void> _handleDelete() async {
    final target = widget.category;
    if (target == null) return;

    final itemCount = ref
        .read(catalogMockProvider)
        .itemCountForCategory(target.id);
    if (itemCount > 0) {
      RToast.show(
        context,
        message:
            'Masih ada $itemCount menu di "${target.name}". Pindahin atau hapus menunya dulu ya.',
        tone: RToastTone.warning,
      );
      return;
    }

    final confirmed = await RConfirmDialog.show(
      context,
      title: 'Hapus Kategori Ini?',
      message: 'Kategori "${target.name}" bakal dihapus dari daftar.',
      confirmLabel: 'Hapus',
      tone: RConfirmDialogTone.danger,
    );
    if (!confirmed || !mounted) return;

    ref.read(catalogMockProvider.notifier).deleteCategory(target.id);
    Navigator.of(context).pop();
    RToast.show(
      context,
      message: 'Sip, kategori "${target.name}" udah dihapus.',
      tone: RToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RBottomSheet(
      title: _isEditing ? 'Edit Kategori' : 'Kategori Baru',
      subtitle: 'Biar menu lebih gampang dicari kasir pas lagi ramai.',
      footer: Row(
        children: [
          if (_isEditing) ...[
            RButton.icon(
              key: const ValueKey('category_delete_button'),
              icon: const Icon(LucideIcons.trash2, size: 18),
              variant: RButtonVariant.danger,
              tooltip: 'Hapus kategori',
              onPressed: _handleDelete,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: RButton(
              key: const ValueKey('category_save_button'),
              label: _isEditing ? 'Simpan Perubahan' : 'Simpan Kategori',
              onPressed: _handleSave,
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            RTextField(
              key: const ValueKey('category_name_field'),
              controller: _nameController,
              label: 'Nama Kategori',
              hint: 'Misal: Kopi, Makanan Berat, Dessert',
              isRequired: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSave(),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Nama kategorinya diisi dulu ya.';
                }
                return null;
              },
            ),
            const SizedBox(height: PosTokens.sectionGap),
            RSwitch(
              value: _isActive,
              label: 'Tampilin di Kasir',
              subtitle: 'Matiin kalau mau disembunyiin sementara.',
              onChanged: (next) => setState(() => _isActive = next),
            ),
          ],
        ),
      ),
    );
  }
}
