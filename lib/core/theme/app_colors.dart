import 'package:material_ui/material_ui.dart';

/// Brand and semantic F&B POS color tokens for `redneck_pos`.
///
/// Follows the **Espresso Charcoal + Burnt Terracotta** palette so primary
/// cashier CTAs remain warm and unmistakable while keeping pure crimson
/// reserved exclusively for Void / Cancel / Error actions.
abstract final class AppColors {
  // Brand & structural inks
  static const Color brandPrimary = Color(0xFFD94E28);
  static const Color brandPrimaryDark = Color(0xFFEF6C45);
  static const Color brandPrimaryContainerLight = Color(0xFFFDE8E1);
  static const Color brandOnPrimaryContainerLight = Color(0xFF6B1E09);
  static const Color brandPrimaryContainerDark = Color(0xFF5A1D0B);
  static const Color brandOnPrimaryContainerDark = Color(0xFFFFDBD0);

  static const Color espressoCharcoal = Color(0xFF1C1917);
  static const Color warmStone = Color(0xFF5A6068);

  // Secondary button / action accent (Deep Teal, warm-cool balance with Terracotta & Espresso)
  static const Color accentTeal = Color(0xFF0F766E);
  static const Color accentTealDark = Color(0xFF2DD4BF);

  // Light surfaces (Crisp Off-White canvas for clean contrast against #FFFFFF cards)
  static const Color surfaceLight = Color(0xFFF8F9FA);
  static const Color surfaceContainerLowestLight = Color(0xFFFFFFFF);
  static const Color surfaceContainerLowLight = Color(0xFFF1F3F5);
  static const Color surfaceContainerLight = Color(0xFFE9ECEF);
  static const Color surfaceContainerHighestLight = Color(0xFFDEE2E6);
  static const Color outlineVariantLight = Color(0xFFD5D9DF);

  // Dark surfaces (Deep Espresso)
  static const Color surfaceDark = Color(0xFF141210);
  static const Color surfaceContainerLowestDark = Color(0xFF0E0C0B);
  static const Color surfaceContainerLowDark = Color(0xFF1E1B18);
  static const Color surfaceContainerDark = Color(0xFF26221E);
  static const Color surfaceContainerHighestDark = Color(0xFF332D28);
  static const Color outlineVariantDark = Color(0xFF443D36);

  // Semantic F&B POS accents
  static const Color paidEmerald = Color(0xFF059669);
  static const Color openBillAmber = Color(0xFFD97706);
  static const Color dineInCobalt = Color(0xFF2563EB);
  static const Color takeawayTeal = Color(0xFF0D9488);
  static const Color voidCrimson = Color(0xFFDC2626);
}
