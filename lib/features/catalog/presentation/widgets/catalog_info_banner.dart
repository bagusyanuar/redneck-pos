import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';

/// Visual emphasis tones for [CatalogInfoBanner].
enum CatalogInfoBannerTone { brand, info }

/// Reusable compact info/tip banner with a solid icon badge, title,
/// description, and an optional dismiss action for catalog management tabs.
class CatalogInfoBanner extends StatelessWidget {
  const CatalogInfoBanner({
    required this.icon,
    required this.title,
    required this.description,
    this.tone = CatalogInfoBannerTone.info,
    this.padding = const EdgeInsets.fromLTRB(
      PosTokens.screenPadding,
      12,
      PosTokens.screenPadding,
      8,
    ),
    this.onDismiss,
    this.dismissKey,
    this.dismissTooltip = 'Tutup petunjuk',
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final CatalogInfoBannerTone tone;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onDismiss;
  final Key? dismissKey;
  final String dismissTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    final (
      Color backgroundColor,
      Color borderColor,
      Color iconBg,
      Color iconFg,
      Color titleColor,
      Color descColor,
    ) = switch (tone) {
      CatalogInfoBannerTone.brand => (
        colorScheme.primaryContainer,
        colorScheme.primary.withValues(alpha: 0.22),
        colorScheme.primary,
        colorScheme.onPrimary,
        colorScheme.onPrimaryContainer,
        colorScheme.onPrimaryContainer.withValues(alpha: 0.88),
      ),
      CatalogInfoBannerTone.info => () {
        final accent = isDark
            ? const Color(0xFF60A5FA)
            : AppColors.dineInCobalt;
        return (
          accent.withValues(alpha: isDark ? 0.14 : 0.08),
          accent.withValues(alpha: isDark ? 0.28 : 0.18),
          accent,
          isDark ? AppColors.espressoCharcoal : Colors.white,
          colorScheme.onSurface,
          colorScheme.onSurface.withValues(alpha: 0.78),
        );
      }(),
    };

    return Padding(
      padding: padding,
      child: RCard(
        variant: RCardVariant.tonal,
        borderRadius: PosTokens.controlRadiusLarge,
        backgroundColor: backgroundColor,
        borderSide: BorderSide(color: borderColor),
        padding: onDismiss != null
            ? const EdgeInsets.fromLTRB(12, 11, 4, 11)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: iconFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: textTheme.bodySmall?.copyWith(
                      color: descColor,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              Tooltip(
                message: dismissTooltip,
                child: InkWell(
                  key: dismissKey,
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: Icon(
                        LucideIcons.x,
                        size: 15,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
