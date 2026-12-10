import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Semi-headless radio control for single-choice F&B POS options (e.g.,
/// Hot/Ice variants, Dine-in/Takeaway, or payment tender selection).
class RRadio<T> extends StatelessWidget {
  const RRadio({
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.labelWidget,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.size = 20.0,
    this.activeColor,
    this.borderColor,
    this.animationDuration = const Duration(milliseconds: 180),
    super.key,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final Widget? labelWidget;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final double size;
  final Color? activeColor;
  final Color? borderColor;
  final Duration animationDuration;

  bool get _isSelected => value == groupValue;
  bool get _isEnabled => onChanged != null;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final resolvedActiveColor = activeColor ?? colorScheme.primary;
    final resolvedBorderColor = _isSelected
        ? resolvedActiveColor
        : (borderColor ?? colorScheme.outlineVariant);

    final effectiveBorderColor = _isEnabled
        ? resolvedBorderColor
        : resolvedBorderColor.withValues(alpha: 0.45);
    final effectiveDotColor = _isEnabled
        ? resolvedActiveColor
        : resolvedActiveColor.withValues(alpha: 0.45);

    final radioCircle = AnimatedContainer(
      duration: animationDuration,
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surfaceContainerLowest,
        border: Border.all(
          color: effectiveBorderColor,
          width: _isSelected ? 1.5 : 1.2,
        ),
      ),
      child: Center(
        child: AnimatedScale(
          duration: animationDuration,
          curve: Curves.easeOutBack,
          scale: _isSelected ? 1.0 : 0.0,
          child: Container(
            width: size * 0.5,
            height: size * 0.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: effectiveDotColor,
            ),
          ),
        ),
      ),
    );

    final resolvedLabel =
        labelWidget ??
        (label != null
            ? Text(
                label!,
                style: textTheme.bodyMedium?.copyWith(
                  color: _isEnabled
                      ? colorScheme.onSurface
                      : colorScheme.onSurface.withValues(alpha: 0.45),
                  fontWeight: FontWeight.w500,
                ),
              )
            : null);

    final resolvedSubtitle =
        subtitleWidget ??
        (subtitle != null
            ? Text(
                subtitle!,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            : null);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: _isSelected,
      enabled: _isEnabled,
      child: InkWell(
        onTap: _isEnabled ? () => onChanged!(value) : null,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusSmall),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PosTokens.minTouchTarget,
            minWidth: PosTokens.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: resolvedSubtitle != null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    top: resolvedSubtitle != null ? 2 : 0,
                  ),
                  child: radioCircle,
                ),
                if (resolvedLabel != null || resolvedSubtitle != null) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?resolvedLabel,
                        if (resolvedSubtitle != null) ...[
                          const SizedBox(height: 2),
                          resolvedSubtitle,
                        ],
                      ],
                    ),
                  ),
                ],
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
