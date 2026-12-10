import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Visual surface variants for [RCard].
///
/// - [elevated]: Default base card using surface contrast + ultra-soft shadow
///   with no border in light mode (and subtle tonal lift in dark mode).
/// - [tonal]: Shadowless container for nested cards inside bottom sheets/modals.
/// - [outlined]: Explicit border for selected states or flat high-density lists.
enum RCardVariant { elevated, tonal, outlined }

/// Reusable card container with Material 3 surface layering, clipped tap
/// ripples, and optional [header] and [footer] slots.
class RCard extends StatelessWidget {
  const RCard({
    required this.child,
    this.header,
    this.footer,
    this.onTap,
    this.variant = RCardVariant.elevated,
    this.backgroundColor,
    this.padding,
    this.borderRadius,
    this.borderSide,
    this.shadows,
    this.headerSpacing = 8.0,
    this.footerSpacing = 8.0,
    super.key,
  });

  final Widget child;
  final Widget? header;
  final Widget? footer;
  final VoidCallback? onTap;
  final RCardVariant variant;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;
  final BorderSide? borderSide;
  final List<BoxShadow>? shadows;
  final double headerSpacing;
  final double footerSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius ?? PosTokens.cardRadius);

    final resolvedBackground =
        backgroundColor ??
        switch (variant) {
          RCardVariant.elevated =>
            isDark
                ? colorScheme.surfaceContainerLow
                : colorScheme.surfaceContainerLowest,
          RCardVariant.tonal =>
            isDark
                ? colorScheme.surfaceContainer
                : colorScheme.surfaceContainerLow,
          RCardVariant.outlined =>
            isDark
                ? colorScheme.surfaceContainerLow
                : colorScheme.surfaceContainerLowest,
        };

    final resolvedBorder =
        borderSide ??
        switch (variant) {
          RCardVariant.elevated =>
            isDark
                ? BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.18),
                  )
                : BorderSide.none,
          RCardVariant.tonal => BorderSide.none,
          RCardVariant.outlined => BorderSide(
            color: colorScheme.outlineVariant,
          ),
        };

    final resolvedShadows =
        shadows ??
        switch (variant) {
          RCardVariant.elevated =>
            isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          RCardVariant.tonal || RCardVariant.outlined => const [],
        };

    final content = Padding(
      padding: padding ?? const EdgeInsets.all(PosTokens.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null) ...[header!, SizedBox(height: headerSpacing)],
          child,
          if (footer != null) ...[SizedBox(height: footerSpacing), footer!],
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: resolvedShadows,
      ),
      child: Material(
        color: resolvedBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: resolvedBorder,
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(onTap: onTap, borderRadius: radius, child: content)
            : content,
      ),
    );
  }
}
