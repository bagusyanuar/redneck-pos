import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Visual style variants for [RBadge].
enum RBadgeVariant { tonal, solid, outlined }

/// Semantic color tones aligned with F&B POS states.
enum RBadgeTone { primary, neutral, success, warning, info, teal, error }

/// Size presets for [RBadge].
enum RBadgeSize { small, medium, large }

/// Status and tag badge for F&B POS states (e.g., Paid, Open Bill, Dine-in,
/// Takeaway, Void, Pro).
class RBadge extends StatelessWidget {
  const RBadge({
    this.label,
    this.child,
    this.leading,
    this.trailing,
    this.variant = RBadgeVariant.tonal,
    this.tone = RBadgeTone.primary,
    this.size = RBadgeSize.medium,
    this.showDot = false,
    this.borderRadius = PosTokens.pillRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.padding,
    this.onTap,
    super.key,
  }) : assert(
         label != null || child != null,
         'Either label or child must be provided to RBadge.',
       );

  final String? label;
  final Widget? child;
  final Widget? leading;
  final Widget? trailing;
  final RBadgeVariant variant;
  final RBadgeTone tone;
  final RBadgeSize size;
  final bool showDot;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  EdgeInsetsGeometry get _resolvedPadding =>
      padding ??
      switch (size) {
        RBadgeSize.small => const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2,
        ),
        RBadgeSize.medium => const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        RBadgeSize.large => const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
      };

  (Color accent, Color onSolid) _resolveToneColors(
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return switch (tone) {
      RBadgeTone.primary => (colorScheme.primary, colorScheme.onPrimary),
      RBadgeTone.neutral => (
        colorScheme.onSurfaceVariant,
        colorScheme.inverseSurface,
      ),
      RBadgeTone.success => (
        isDark ? const Color(0xFF34D399) : AppColors.paidEmerald,
        isDark ? AppColors.espressoCharcoal : Colors.white,
      ),
      RBadgeTone.warning => (
        isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber,
        isDark ? AppColors.espressoCharcoal : Colors.white,
      ),
      RBadgeTone.info => (
        isDark ? const Color(0xFF60A5FA) : AppColors.dineInCobalt,
        isDark ? AppColors.espressoCharcoal : Colors.white,
      ),
      RBadgeTone.teal => (
        isDark ? const Color(0xFF2DD4BF) : AppColors.takeawayTeal,
        isDark ? AppColors.espressoCharcoal : Colors.white,
      ),
      RBadgeTone.error => (colorScheme.error, colorScheme.onError),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final (accent, onSolid) = _resolveToneColors(colorScheme, isDark);

    final resolvedBg =
        backgroundColor ??
        switch (variant) {
          RBadgeVariant.tonal => accent.withValues(alpha: 0.12),
          RBadgeVariant.solid => accent,
          RBadgeVariant.outlined => colorScheme.surface,
        };

    final resolvedFg =
        foregroundColor ??
        switch (variant) {
          RBadgeVariant.tonal || RBadgeVariant.outlined => accent,
          RBadgeVariant.solid => onSolid,
        };

    final resolvedBorder =
        borderColor ??
        switch (variant) {
          RBadgeVariant.outlined => accent.withValues(alpha: 0.45),
          RBadgeVariant.tonal || RBadgeVariant.solid => Colors.transparent,
        };

    final textStyle = switch (size) {
      RBadgeSize.small => textTheme.labelSmall,
      RBadgeSize.medium => textTheme.labelMedium,
      RBadgeSize.large => textTheme.labelLarge,
    }?.copyWith(color: resolvedFg, fontWeight: FontWeight.w600);

    final dotSize = switch (size) {
      RBadgeSize.small => 5.0,
      RBadgeSize.medium => 6.0,
      RBadgeSize.large => 7.0,
    };

    final radius = BorderRadius.circular(borderRadius);

    final content = Padding(
      padding: _resolvedPadding,
      child: DefaultTextStyle.merge(
        style: textStyle,
        child: IconTheme.merge(
          data: IconThemeData(color: resolvedFg, size: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: resolvedFg,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              if (leading != null) ...[leading!, const SizedBox(width: 4)],
              Flexible(
                child:
                    child ??
                    Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (trailing != null) ...[const SizedBox(width: 4), trailing!],
            ],
          ),
        ),
      ),
    );

    final badge = Material(
      color: resolvedBg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: resolvedBorder, width: 1.0),
      ),
      child: onTap != null
          ? InkWell(borderRadius: radius, onTap: onTap, child: content)
          : content,
    );

    if (onTap == null) return badge;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Align(
          alignment: Alignment.center,
          widthFactor: 1.0,
          child: badge,
        ),
      ),
    );
  }
}
