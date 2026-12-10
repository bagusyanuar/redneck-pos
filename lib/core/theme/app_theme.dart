import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';

/// Material 3 theme configuration for Light and Dark modes using
/// **Outfit** (headings) + **Inter** (UI & tabular numeric figures).
abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brandPrimary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.brandPrimary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.brandPrimaryContainerLight,
          onPrimaryContainer: AppColors.brandOnPrimaryContainerLight,
          secondary: AppColors.espressoCharcoal,
          onSecondary: Colors.white,
          error: AppColors.voidCrimson,
          onError: Colors.white,
          surface: AppColors.surfaceLight,
          onSurface: AppColors.espressoCharcoal,
          onSurfaceVariant: AppColors.warmStone,
          surfaceContainerLowest: AppColors.surfaceContainerLowestLight,
          surfaceContainerLow: AppColors.surfaceContainerLowLight,
          surfaceContainer: AppColors.surfaceContainerLight,
          surfaceContainerHighest: AppColors.surfaceContainerHighestLight,
          outlineVariant: AppColors.outlineVariantLight,
        );

    return _buildTheme(colorScheme);
  }

  static ThemeData get dark {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brandPrimary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.brandPrimaryDark,
          onPrimary: Colors.white,
          primaryContainer: AppColors.brandPrimaryContainerDark,
          onPrimaryContainer: AppColors.brandOnPrimaryContainerDark,
          error: AppColors.voidCrimson,
          onError: Colors.white,
          surface: AppColors.surfaceDark,
          surfaceContainerLowest: AppColors.surfaceContainerLowestDark,
          surfaceContainerLow: AppColors.surfaceContainerLowDark,
          surfaceContainer: AppColors.surfaceContainerDark,
          surfaceContainerHighest: AppColors.surfaceContainerHighestDark,
          outlineVariant: AppColors.outlineVariantDark,
        );

    return _buildTheme(colorScheme);
  }

  static ThemeData _buildTheme(ColorScheme colorScheme) {
    final baseTheme = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    // TODO(offline-fonts): Bundle Outfit and Inter .ttf assets under
    // assets/fonts/ before field release so first-launch offline renders match.
    final bodyTextTheme = GoogleFonts.interTextTheme(baseTheme.textTheme);
    final displayTextTheme = GoogleFonts.outfitTextTheme(baseTheme.textTheme);

    final textTheme = bodyTextTheme.copyWith(
      displayLarge: displayTextTheme.displayLarge,
      displayMedium: displayTextTheme.displayMedium,
      displaySmall: displayTextTheme.displaySmall,
      headlineLarge: displayTextTheme.headlineLarge,
      headlineMedium: displayTextTheme.headlineMedium,
      headlineSmall: displayTextTheme.headlineSmall,
      titleLarge: displayTextTheme.titleLarge,
      titleMedium: displayTextTheme.titleMedium,
      titleSmall: displayTextTheme.titleSmall,
    );

    return baseTheme.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
