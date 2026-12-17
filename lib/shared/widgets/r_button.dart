import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Visual hierarchy variants for [RButton].
enum RButtonVariant { primary, accent, outlined, text, danger }

/// Size presets for [RButton].
enum RButtonSize { small, medium, large }

/// Reusable Redneck POS button with [RButtonVariant] hierarchy, [RButtonSize]
/// presets, built-in [isLoading] and [disabled] states, slot-based
/// [child]/[leading] composition, and an icon-only [RButton.icon] constructor.
class RButton extends StatelessWidget {
  const RButton({
    required this.onPressed,
    this.label,
    this.child,
    this.leading,
    this.variant = RButtonVariant.primary,
    this.size = RButtonSize.medium,
    this.isLoading = false,
    this.disabled = false,
    this.isFullWidth = true,
    this.borderRadius,
    this.tooltip,
    this.style,
    super.key,
  }) : icon = null,
       _isIconOnly = false,
       assert(
         label != null || child != null,
         'Either label or child must be provided to RButton.',
       );

  /// Creates a square icon-only button sharing [RButton] variants and sizes.
  const RButton.icon({
    required Widget this.icon,
    required this.onPressed,
    this.variant = RButtonVariant.primary,
    this.size = RButtonSize.medium,
    this.isLoading = false,
    this.disabled = false,
    this.borderRadius,
    this.tooltip,
    this.style,
    super.key,
  }) : label = null,
       child = null,
       leading = null,
       isFullWidth = false,
       _isIconOnly = true;

  final VoidCallback? onPressed;
  final String? label;
  final Widget? child;
  final Widget? leading;
  final Widget? icon;
  final RButtonVariant variant;
  final RButtonSize size;
  final bool isLoading;
  final bool disabled;
  final bool isFullWidth;
  final double? borderRadius;
  final String? tooltip;
  final bool _isIconOnly;

  /// Optional [ButtonStyle] merged on top of the variant's default style.
  final ButtonStyle? style;

  double get _resolvedBorderRadius =>
      borderRadius ??
      switch (size) {
        RButtonSize.small => PosTokens.controlRadiusSmall,
        RButtonSize.medium => PosTokens.controlRadiusMedium,
        RButtonSize.large => PosTokens.controlRadiusLarge,
      };

  double get _height => switch (size) {
    RButtonSize.small => PosTokens.controlHeightSmall,
    RButtonSize.medium => PosTokens.controlHeightMedium,
    RButtonSize.large => PosTokens.controlHeightLarge,
  };

  EdgeInsetsGeometry get _padding => _isIconOnly
      ? EdgeInsets.zero
      : switch (size) {
          RButtonSize.small => const EdgeInsets.symmetric(horizontal: 14),
          RButtonSize.medium => const EdgeInsets.symmetric(horizontal: 20),
          RButtonSize.large => const EdgeInsets.symmetric(horizontal: 24),
        };

  ButtonStyle _buildBaseStyle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_resolvedBorderRadius),
    );
    final minimumSize = _isIconOnly
        ? Size(PosTokens.minTouchTarget, _height)
        : (isFullWidth
              ? Size.fromHeight(_height)
              : Size(PosTokens.minTouchTarget, _height));
    final fixedSize = _isIconOnly ? Size(_height, _height) : null;

    return switch (variant) {
      RButtonVariant.primary => FilledButton.styleFrom(
        minimumSize: minimumSize,
        fixedSize: fixedSize,
        padding: _padding,
        shape: shape,
        disabledBackgroundColor: colorScheme.primary.withValues(alpha: 0.32),
        disabledForegroundColor: colorScheme.onPrimary.withValues(alpha: 0.85),
      ),
      RButtonVariant.accent => FilledButton.styleFrom(
        backgroundColor: colorScheme.tertiary,
        foregroundColor: colorScheme.onTertiary,
        minimumSize: minimumSize,
        fixedSize: fixedSize,
        padding: _padding,
        shape: shape,
        disabledBackgroundColor: colorScheme.tertiary.withValues(alpha: 0.32),
        disabledForegroundColor: colorScheme.onTertiary.withValues(alpha: 0.85),
      ),
      RButtonVariant.outlined => OutlinedButton.styleFrom(
        foregroundColor: colorScheme.onSurface,
        minimumSize: minimumSize,
        fixedSize: fixedSize,
        padding: _padding,
        shape: shape,
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      RButtonVariant.text => TextButton.styleFrom(
        minimumSize: minimumSize,
        fixedSize: fixedSize,
        padding: _padding,
        shape: shape,
      ),
      RButtonVariant.danger => FilledButton.styleFrom(
        backgroundColor: colorScheme.error,
        foregroundColor: colorScheme.onError,
        minimumSize: minimumSize,
        fixedSize: fixedSize,
        padding: _padding,
        shape: shape,
        disabledBackgroundColor: colorScheme.error.withValues(alpha: 0.32),
        disabledForegroundColor: colorScheme.onError.withValues(alpha: 0.85),
      ),
    };
  }

  Widget _buildContent(BuildContext context) {
    if (isLoading) {
      final colorScheme = Theme.of(context).colorScheme;
      final indicatorColor = switch (variant) {
        RButtonVariant.primary => colorScheme.onPrimary,
        RButtonVariant.accent => colorScheme.onTertiary,
        RButtonVariant.outlined => colorScheme.onSurface,
        RButtonVariant.text => colorScheme.primary,
        RButtonVariant.danger => colorScheme.onError,
      };

      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: indicatorColor),
      );
    }

    if (_isIconOnly) return icon!;

    final content =
        child ?? Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (leading == null) return content;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        leading!,
        const SizedBox(width: 8),
        Flexible(child: content),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = (isLoading || disabled) ? null : onPressed;
    final baseStyle = _buildBaseStyle(context);
    final mergedStyle = style?.merge(baseStyle) ?? baseStyle;
    final content = _buildContent(context);

    final button = switch (variant) {
      RButtonVariant.primary ||
      RButtonVariant.accent ||
      RButtonVariant.danger => FilledButton(
        onPressed: effectiveOnPressed,
        style: mergedStyle,
        child: content,
      ),
      RButtonVariant.outlined => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: mergedStyle,
        child: content,
      ),
      RButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        style: mergedStyle,
        child: content,
      ),
    };

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
