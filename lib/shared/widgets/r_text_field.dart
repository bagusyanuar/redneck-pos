import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Visual surface variants for [RTextField].
enum RTextFieldVariant { outlined, tonal }

/// Size presets for [RTextField] and [RPasswordField].
enum RTextFieldSize { small, medium, large }

/// Semi-headless text field aligned with [RButton] height presets and
/// animated primary focus highlights.
class RTextField extends StatefulWidget {
  const RTextField({
    this.label,
    this.labelWidget,
    this.labelStyle,
    this.labelSpacing = 6.0,
    this.hint,
    this.helperText,
    this.isRequired = false,
    this.prefixIcon,
    this.suffixIcon,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.size = RTextFieldSize.medium,
    this.variant = RTextFieldVariant.outlined,
    this.style,
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.borderWidth = 1.0,
    this.borderRadius,
    this.focusAnimationDuration = const Duration(milliseconds: 220),
    this.contentPadding,
    this.decoration,
    super.key,
  });

  final String? label;
  final Widget? labelWidget;
  final TextStyle? labelStyle;
  final double labelSpacing;
  final String? hint;
  final String? helperText;
  final bool isRequired;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final bool obscureText;
  final bool readOnly;
  final bool? enabled;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final RTextFieldSize size;
  final RTextFieldVariant variant;
  final TextStyle? style;
  final Color? fillColor;
  final Color? borderColor;
  final Color? focusedBorderColor;
  final double borderWidth;
  final double? borderRadius;
  final Duration focusAnimationDuration;
  final EdgeInsetsGeometry? contentPadding;
  final InputDecoration? decoration;

  @override
  State<RTextField> createState() => _RTextFieldState();
}

class _RTextFieldState extends State<RTextField> {
  bool _isFocused = false;

  double get _resolvedBorderRadius =>
      widget.borderRadius ??
      switch (widget.size) {
        RTextFieldSize.small => PosTokens.controlRadiusSmall,
        RTextFieldSize.medium => PosTokens.controlRadiusMedium,
        RTextFieldSize.large => PosTokens.controlRadiusLarge,
      };

  double get _iconSize => switch (widget.size) {
    RTextFieldSize.small => 16.0,
    RTextFieldSize.medium => 18.0,
    RTextFieldSize.large => 20.0,
  };

  double get _horizontalPadding => switch (widget.size) {
    RTextFieldSize.small => 12.0,
    RTextFieldSize.medium => 14.0,
    RTextFieldSize.large => 16.0,
  };

  double get _iconTextGap => switch (widget.size) {
    RTextFieldSize.small => 6.0,
    RTextFieldSize.medium => 8.0,
    RTextFieldSize.large => 10.0,
  };

  EdgeInsetsGeometry get _resolvedPadding =>
      widget.contentPadding ??
      switch (widget.size) {
        RTextFieldSize.small => const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        RTextFieldSize.medium => const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        RTextFieldSize.large => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      };

  Color _resolveFillColor(ColorScheme colorScheme) {
    if (widget.fillColor != null) return widget.fillColor!;
    return switch (widget.variant) {
      RTextFieldVariant.outlined => colorScheme.surface,
      RTextFieldVariant.tonal => colorScheme.surfaceContainerLow,
    };
  }

  Color _resolveRestingBorderColor(ColorScheme colorScheme) {
    if (widget.borderColor != null) return widget.borderColor!;
    return switch (widget.variant) {
      RTextFieldVariant.outlined => colorScheme.outlineVariant,
      RTextFieldVariant.tonal => Colors.transparent,
    };
  }

  TextStyle? _resolveTextStyle(BuildContext context) {
    if (widget.style != null) return widget.style;
    final textTheme = Theme.of(context).textTheme;
    return switch (widget.size) {
      RTextFieldSize.small => textTheme.bodyMedium,
      RTextFieldSize.medium => textTheme.bodyLarge,
      RTextFieldSize.large => textTheme.bodyLarge?.copyWith(fontSize: 17),
    };
  }

  InputDecoration _buildDecoration(
    BuildContext context,
    Color animatedBorderColor,
  ) {
    if (widget.decoration != null) return widget.decoration!;

    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final resolvedTextStyle = _resolveTextStyle(context);
    final radius = BorderRadius.circular(_resolvedBorderRadius);
    final isEnabled = widget.enabled ?? true;
    final activeSide = BorderSide(
      color: animatedBorderColor,
      width: widget.borderWidth,
    );
    final iconColor = !isEnabled
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
        : (_isFocused
              ? (widget.focusedBorderColor ?? colorScheme.primary)
              : colorScheme.onSurfaceVariant);

    return InputDecoration(
      hintText: widget.hint,
      hintStyle: resolvedTextStyle?.copyWith(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
      helperText: widget.helperText,
      helperStyle: textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      isDense: true,
      filled: true,
      fillColor: _resolveFillColor(colorScheme),
      prefixIcon: widget.prefixIcon != null
          ? IconTheme.merge(
              data: IconThemeData(size: _iconSize),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: _horizontalPadding,
                  end: _iconTextGap,
                ),
                child: widget.prefixIcon,
              ),
            )
          : null,
      suffixIcon: widget.suffixIcon != null
          ? IconTheme.merge(
              data: IconThemeData(size: _iconSize),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 8,
                  end: _horizontalPadding,
                ),
                child: widget.suffixIcon,
              ),
            )
          : null,
      prefixIconColor: iconColor,
      suffixIconColor: colorScheme.onSurfaceVariant,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      border: OutlineInputBorder(borderRadius: radius, borderSide: activeSide),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: activeSide,
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: _resolveRestingBorderColor(colorScheme)
              .withValues(alpha: 0.45),
          width: widget.borderWidth,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: activeSide,
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: colorScheme.error,
          width: widget.borderWidth,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: colorScheme.error,
          width: widget.borderWidth,
        ),
      ),
      contentPadding: _resolvedPadding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final resolvedLabelStyle =
        widget.labelStyle ??
        textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        );

    final resolvedLabel =
        widget.labelWidget ??
        (widget.label != null
            ? (widget.isRequired
                  ? Text.rich(
                      TextSpan(
                        text: widget.label!,
                        style: resolvedLabelStyle,
                        children: [
                          TextSpan(
                            text: ' *',
                            style: resolvedLabelStyle?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Text(widget.label!, style: resolvedLabelStyle))
            : null);

    final resolvedTextStyle = _resolveTextStyle(context);

    final targetBorderColor = _isFocused
        ? (widget.focusedBorderColor ?? colorScheme.primary)
        : _resolveRestingBorderColor(colorScheme);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (resolvedLabel != null) ...[
          resolvedLabel,
          SizedBox(height: widget.labelSpacing),
        ],
        Focus(
          onFocusChange: (focused) {
            if (_isFocused != focused) {
              setState(() => _isFocused = focused);
            }
          },
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: targetBorderColor),
            duration: widget.focusAnimationDuration,
            curve: Curves.easeOutCubic,
            builder: (context, animatedColor, _) {
              return TextFormField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                initialValue: widget.initialValue,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                textCapitalization: widget.textCapitalization,
                inputFormatters: widget.inputFormatters,
                autofillHints: widget.autofillHints,
                validator: widget.validator,
                autovalidateMode: widget.autovalidateMode,
                onChanged: widget.onChanged,
                onFieldSubmitted: widget.onFieldSubmitted,
                onTap: widget.onTap,
                obscureText: widget.obscureText,
                readOnly: widget.readOnly,
                enabled: widget.enabled,
                maxLines: widget.obscureText ? 1 : widget.maxLines,
                minLines: widget.minLines,
                maxLength: widget.maxLength,
                style: resolvedTextStyle,
                decoration: _buildDecoration(
                  context,
                  animatedColor ?? targetBorderColor,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Interactive icon action for [RTextField] suffixes without circular overlay
/// bloat.
class RFieldIconAction extends StatefulWidget {
  const RFieldIconAction({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.enabled = true,
    this.color,
    this.hoverColor,
    super.key,
  });

  final Widget icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool enabled;
  final Color? color;
  final Color? hoverColor;

  @override
  State<RFieldIconAction> createState() => _RFieldIconActionState();
}

class _RFieldIconActionState extends State<RFieldIconAction> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedColor = !widget.enabled
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
        : (_isHovered
              ? (widget.hoverColor ?? colorScheme.primary)
              : (widget.color ?? colorScheme.onSurfaceVariant));

    final interactive = Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.tooltip,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: widget.enabled
            ? (_) => setState(() => _isHovered = true)
            : null,
        onExit: widget.enabled
            ? (_) => setState(() => _isHovered = false)
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: IconTheme.merge(
            data: IconThemeData(color: resolvedColor),
            child: widget.icon,
          ),
        ),
      ),
    );

    if (widget.tooltip == null) return interactive;
    return Tooltip(message: widget.tooltip, child: interactive);
  }
}
