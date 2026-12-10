import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// Option item for [RSelectField].
class RSelectOption<T> {
  const RSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
  });

  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
}

/// Mobile-first select field styled like [RTextField] that opens an
/// [RBottomSheet] picker for comfortable one-handed selection.
class RSelectField<T> extends StatelessWidget {
  const RSelectField({
    required this.options,
    required this.onChanged,
    this.value,
    this.label,
    this.hint = 'Pilih opsi',
    this.sheetTitle,
    this.isRequired = false,
    this.enabled = true,
    this.searchable = false,
    this.searchHint = 'Cari...',
    this.prefixIcon,
    this.size = RTextFieldSize.medium,
    this.variant = RTextFieldVariant.outlined,
    this.validator,
    super.key,
  });

  final List<RSelectOption<T>> options;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? label;
  final String hint;
  final String? sheetTitle;
  final bool isRequired;
  final bool enabled;
  final bool searchable;
  final String searchHint;
  final Widget? prefixIcon;
  final RTextFieldSize size;
  final RTextFieldVariant variant;
  final FormFieldValidator<T>? validator;

  RSelectOption<T>? get _selectedOption {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }

  Future<void> _openPicker(
    BuildContext context,
    FormFieldState<T> fieldState,
  ) async {
    if (!enabled) return;

    final picked = await RBottomSheet.show<T>(
      context: context,
      builder: (_) => _SelectSheetBody<T>(
        title: sheetTitle ?? label ?? 'Pilih Opsi',
        options: options,
        selectedValue: value,
        searchable: searchable,
        searchHint: searchHint,
      ),
    );

    if (picked != null) {
      fieldState.didChange(picked);
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedOption;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return FormField<T>(
      initialValue: value,
      validator: validator,
      builder: (fieldState) {
        final hasError = fieldState.hasError;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RTextField(
              key: ValueKey('${selected?.value}_${selected?.label}'),
              initialValue: selected?.label ?? '',
              label: label,
              hint: hint,
              isRequired: isRequired,
              readOnly: true,
              enabled: enabled,
              size: size,
              variant: variant,
              prefixIcon: prefixIcon ?? selected?.leading,
              suffixIcon: const Icon(LucideIcons.chevronDown),
              borderColor: hasError ? colorScheme.error : null,
              onTap: () => _openPicker(context, fieldState),
            ),
            if (hasError && fieldState.errorText != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  fieldState.errorText!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SelectSheetBody<T> extends StatefulWidget {
  const _SelectSheetBody({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.searchable,
    required this.searchHint,
  });

  final String title;
  final List<RSelectOption<T>> options;
  final T? selectedValue;
  final bool searchable;
  final String searchHint;

  @override
  State<_SelectSheetBody<T>> createState() => _SelectSheetBodyState<T>();
}

class _SelectSheetBodyState<T> extends State<_SelectSheetBody<T>> {
  String _query = '';

  List<RSelectOption<T>> get _filteredOptions {
    if (_query.trim().isEmpty) return widget.options;
    final q = _query.trim().toLowerCase();
    return widget.options
        .where(
          (o) =>
              o.label.toLowerCase().contains(q) ||
              (o.subtitle?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final items = _filteredOptions;

    return RBottomSheet(
      title: widget.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.searchable) ...[
            RTextField(
              hint: widget.searchHint,
              variant: RTextFieldVariant.tonal,
              prefixIcon: const Icon(LucideIcons.search),
              onChanged: (val) => setState(() => _query = val),
            ),
            const SizedBox(height: 12),
          ],
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Opsi tidak ditemukan.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final option in items)
              _OptionRow<T>(
                option: option,
                isSelected: option.value == widget.selectedValue,
                onTap: () => Navigator.of(context).pop(option.value),
              ),
        ],
      ),
    );
  }
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final RSelectOption<T> option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: PosTokens.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
          ),
          child: Row(
            children: [
              if (option.leading != null) ...[
                option.leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    if (option.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        option.subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                Icon(LucideIcons.check, size: 18, color: colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
