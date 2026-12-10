import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// Password or PIN text field built on top of [RTextField] with a built-in
/// visibility toggle.
class RPasswordField extends StatefulWidget {
  const RPasswordField({
    this.label,
    this.hint,
    this.helperText,
    this.isRequired = false,
    this.prefixIcon,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.password],
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onFieldSubmitted,
    this.enabled,
    this.size = RTextFieldSize.medium,
    this.variant = RTextFieldVariant.outlined,
    super.key,
  });

  final String? label;
  final String? hint;
  final String? helperText;
  final bool isRequired;
  final Widget? prefixIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool? enabled;
  final RTextFieldSize size;
  final RTextFieldVariant variant;

  @override
  State<RPasswordField> createState() => _RPasswordFieldState();
}

class _RPasswordFieldState extends State<RPasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return RTextField(
      label: widget.label,
      hint: widget.hint,
      helperText: widget.helperText,
      isRequired: widget.isRequired,
      prefixIcon: widget.prefixIcon ?? const Icon(LucideIcons.lock),
      suffixIcon: RFieldIconAction(
        icon: Icon(_obscureText ? LucideIcons.eye : LucideIcons.eyeOff),
        tooltip: _obscureText ? 'Tampilkan password' : 'Sembunyikan password',
        enabled: widget.enabled ?? true,
        onTap: () => setState(() => _obscureText = !_obscureText),
      ),
      controller: widget.controller,
      focusNode: widget.focusNode,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      obscureText: _obscureText,
      enabled: widget.enabled,
      size: widget.size,
      variant: widget.variant,
    );
  }
}
