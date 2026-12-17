import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/constants/app_assets.dart';
import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';

/// Square photo/placeholder thumbnail shared by cashier and management menu cards.
class MenuCardThumbnail extends StatelessWidget {
  const MenuCardThumbnail({
    required this.isAvailable,
    this.size = 88,
    this.borderRadius = PosTokens.controlRadiusLarge,
    super.key,
  });

  final bool isAvailable;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final cachePx = (size * 2).round();

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          width: size,
          height: size,
          color: colorScheme.surfaceContainerLow,
          child: Image.asset(
            AppAssets.menuPlaceholder,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: cachePx,
            cacheHeight: cachePx,
            errorBuilder: (_, _, _) => Center(
              child: Icon(
                LucideIcons.utensilsCrossed,
                size: 24,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Displays either a mock photo frame or a warm tonal monogram tile for a [MenuItem].
class MenuThumbnail extends StatelessWidget {
  const MenuThumbnail({
    required this.name,
    required this.tone,
    this.hasMockPhoto = false,
    this.isAvailable = true,
    this.size = 56,
    this.borderRadius = PosTokens.controlRadiusLarge,
    super.key,
  });

  final String name;
  final MenuMonogramTone tone;
  final bool hasMockPhoto;
  final bool isAvailable;
  final double size;
  final double borderRadius;

  /// Extracts 1–2 uppercase initials from a menu [name] for monogram fallback.
  static String initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'MN';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  /// Resolves warm `(background, foreground)` surface colors for a [MenuMonogramTone].
  static (Color bg, Color fg) colorsFor(MenuMonogramTone tone, bool isDark) {
    final accent = switch (tone) {
      MenuMonogramTone.terracotta =>
        isDark ? AppColors.brandPrimaryDark : AppColors.brandPrimary,
      MenuMonogramTone.espresso =>
        isDark ? const Color(0xFFD6CFC4) : AppColors.espressoCharcoal,
      MenuMonogramTone.emerald =>
        isDark ? const Color(0xFF34D399) : AppColors.paidEmerald,
      MenuMonogramTone.amber =>
        isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber,
      MenuMonogramTone.cobalt =>
        isDark ? const Color(0xFF60A5FA) : AppColors.dineInCobalt,
      MenuMonogramTone.teal =>
        isDark ? const Color(0xFF2DD4BF) : AppColors.takeawayTeal,
    };

    return (accent.withValues(alpha: isDark ? 0.20 : 0.14), accent);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final (bg, fg) = colorsFor(tone, isDark);

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.55,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(borderRadius),
          border: hasMockPhoto
              ? Border.all(color: fg.withValues(alpha: 0.30))
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              initialsFor(name),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: fg,
              ),
            ),
            if (hasMockPhoto)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isDark
                        ? colorScheme.surfaceContainerHighest
                        : colorScheme.surfaceContainerLowest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.camera, size: 10, color: fg),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
