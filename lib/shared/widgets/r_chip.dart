import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Visual style variants for [RChip].
enum RChipVariant { tonal, outlined, solid }

/// Semantic color tones for [RChip].
enum RChipTone { primary, neutral, success, warning, info, teal, error }

/// Size presets for [RChip].
enum RChipSize { compact, small, medium, large }

/// Interactive chip for menu categories, order filters, and modifier tags.
class RChip extends StatelessWidget {
  const RChip({
    this.label,
    this.child,
    this.leading,
    this.trailing,
    this.count,
    this.selected = false,
    this.showCheckmark = false,
    this.showDot = false,
    this.enabled = true,
    this.variant = RChipVariant.tonal,
    this.tone = RChipTone.primary,
    this.size = RChipSize.medium,
    this.borderRadius = PosTokens.pillRadius,
    this.onTap,
    this.onSelected,
    this.onDeleted,
    this.deleteTooltip = 'Hapus',
    this.backgroundColor,
    this.selectedBackgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.padding,
    super.key,
  }) : assert(
         label != null || child != null,
         'Either label or child must be provided to RChip.',
       );

  final String? label;
  final Widget? child;
  final Widget? leading;
  final Widget? trailing;
  final int? count;
  final bool selected;
  final bool showCheckmark;
  final bool showDot;
  final bool enabled;
  final RChipVariant variant;
  final RChipTone tone;
  final RChipSize size;
  final double borderRadius;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onDeleted;
  final String deleteTooltip;
  final Color? backgroundColor;
  final Color? selectedBackgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;

  bool get _isInteractive =>
      enabled && (onTap != null || onSelected != null || onDeleted != null);

  EdgeInsetsGeometry get _resolvedPadding =>
      padding ??
      switch (size) {
        RChipSize.compact => const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 4,
        ),
        RChipSize.small => const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        RChipSize.medium => const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        RChipSize.large => const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
      };

  (Color accent, Color onSolid) _resolveToneColors(ColorScheme colorScheme) {
    return switch (tone) {
      RChipTone.primary => (colorScheme.primary, colorScheme.onPrimary),
      RChipTone.neutral => (
        colorScheme.onSurfaceVariant,
        colorScheme.inverseSurface,
      ),
      RChipTone.success => (AppColors.paidEmerald, Colors.white),
      RChipTone.warning => (AppColors.openBillAmber, Colors.white),
      RChipTone.info => (AppColors.dineInCobalt, Colors.white),
      RChipTone.teal => (AppColors.takeawayTeal, Colors.white),
      RChipTone.error => (colorScheme.error, colorScheme.onError),
    };
  }

  void _handleTap() {
    if (!enabled) return;
    onSelected?.call(!selected);
    onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final (accent, onSolid) = _resolveToneColors(colorScheme);

    final Color resolvedBg = selected
        ? (selectedBackgroundColor ??
              switch (variant) {
                RChipVariant.tonal => accent.withValues(alpha: 0.14),
                RChipVariant.outlined => accent.withValues(alpha: 0.10),
                RChipVariant.solid => accent,
              })
        : (backgroundColor ??
              switch (variant) {
                RChipVariant.tonal =>
                  isDark
                      ? colorScheme.surfaceContainerLow
                      : colorScheme.surfaceContainerLowest,
                RChipVariant.outlined => colorScheme.surface,
                RChipVariant.solid =>
                  isDark
                      ? colorScheme.surfaceContainerLow
                      : colorScheme.surfaceContainerLowest,
              });

    final Color resolvedFg =
        foregroundColor ??
        (selected
            ? switch (variant) {
                RChipVariant.solid => onSolid,
                RChipVariant.tonal || RChipVariant.outlined =>
                  tone == RChipTone.neutral ? colorScheme.onSurface : accent,
              }
            : colorScheme.onSurfaceVariant);

    final Color resolvedBorder =
        borderColor ??
        (selected
            ? switch (variant) {
                RChipVariant.solid => Colors.transparent,
                RChipVariant.tonal ||
                RChipVariant.outlined => accent.withValues(
                  alpha: tone == RChipTone.neutral ? 0.55 : 0.75,
                ),
              }
            : switch (variant) {
                RChipVariant.tonal => Colors.transparent,
                RChipVariant.outlined => colorScheme.outlineVariant.withValues(
                  alpha: 0.85,
                ),
                RChipVariant.solid => colorScheme.outlineVariant.withValues(
                  alpha: 0.45,
                ),
              });

    final textStyle = switch (size) {
      RChipSize.compact => theme.textTheme.labelSmall,
      RChipSize.small => theme.textTheme.labelSmall,
      RChipSize.medium => theme.textTheme.labelMedium,
      RChipSize.large => theme.textTheme.labelLarge,
    }?.copyWith(color: resolvedFg, fontWeight: FontWeight.w600);

    final iconSize = switch (size) {
      RChipSize.compact => 12.0,
      RChipSize.small => 13.0,
      RChipSize.medium => 15.0,
      RChipSize.large => 16.0,
    };

    final dotSize = switch (size) {
      RChipSize.compact => 5.0,
      RChipSize.small => 6.0,
      RChipSize.medium => 7.0,
      RChipSize.large => 8.0,
    };

    final dotColor = (selected && variant == RChipVariant.solid)
        ? onSolid
        : accent;

    final radius = BorderRadius.circular(borderRadius);
    final hasTapAction = enabled && (onTap != null || onSelected != null);

    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Material(
        color: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: resolvedBg,
            borderRadius: radius,
            border: Border.all(color: resolvedBorder, width: 1.0),
          ),
          child: InkWell(
            onTap: hasTapAction ? _handleTap : null,
            borderRadius: radius,
            splashColor: _isInteractive ? accent.withValues(alpha: 0.12) : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: switch (size) {
                  RChipSize.compact => 32.0,
                  RChipSize.small => 36.0,
                  RChipSize.medium => 40.0,
                  RChipSize.large => PosTokens.minTouchTarget,
                },
              ),
              child: Padding(
                padding: _resolvedPadding,
                child: DefaultTextStyle.merge(
                  style: textStyle,
                  child: IconTheme.merge(
                    data: IconThemeData(color: resolvedFg, size: iconSize),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showCheckmark && selected) ...[
                          Icon(LucideIcons.check, size: iconSize),
                          const SizedBox(width: 6),
                        ] else if (showDot) ...[
                          Container(
                            width: dotSize,
                            height: dotSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dotColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ] else if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child:
                              child ??
                              Text(
                                label!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        ),
                        if (count != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: selected && variant == RChipVariant.solid
                                  ? onSolid.withValues(alpha: 0.2)
                                  : resolvedFg.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                PosTokens.pillRadius,
                              ),
                            ),
                            child: Text(
                              '$count',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: resolvedFg,
                                fontWeight: FontWeight.w700,
                                fontSize:
                                    size == RChipSize.compact ||
                                        size == RChipSize.small
                                    ? 10
                                    : 11,
                              ),
                            ),
                          ),
                        ],
                        if (trailing != null) ...[
                          const SizedBox(width: 6),
                          trailing!,
                        ],
                        if (onDeleted != null) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: enabled ? onDeleted : null,
                            borderRadius: BorderRadius.circular(
                              PosTokens.pillRadius,
                            ),
                            child: Semantics(
                              button: true,
                              label: deleteTooltip,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  LucideIcons.x,
                                  size: iconSize - 1,
                                  color: resolvedFg.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
