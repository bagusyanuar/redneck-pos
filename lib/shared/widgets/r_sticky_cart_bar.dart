import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// Mobile-first floating pill cart bar for one-handed smartphone checkout.
///
/// Displays total item count, [RMoneyText] grand total, an optional secondary
/// action (e.g. "Simpan Bill"), and a primary CTA (e.g. "Bayar") inside a
/// high-contrast Espresso Charcoal capsule.
class RStickyCartBar extends StatelessWidget {
  const RStickyCartBar({
    required this.itemCount,
    required this.totalAmount,
    required this.onPrimaryPressed,
    this.primaryLabel = 'Bayar',
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.onSummaryTap,
    this.isLoading = false,
    super.key,
  });

  final int itemCount;
  final int totalAmount;
  final VoidCallback? onPrimaryPressed;
  final String primaryLabel;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final VoidCallback? onSummaryTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final hasItems = itemCount > 0;

    final pillBg = isDark
        ? colorScheme.surfaceContainerHighest
        : AppColors.espressoCharcoal;
    final pillFg = isDark ? colorScheme.onSurface : Colors.white;
    final pillSubtleFg = isDark
        ? colorScheme.onSurfaceVariant
        : Colors.white.withValues(alpha: 0.72);
    final pillBadgeBg = isDark
        ? colorScheme.surfaceContainerLow
        : Colors.white.withValues(alpha: 0.12);
    final pillBorder = isDark
        ? BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.45))
        : BorderSide.none;
    final pillRadius = BorderRadius.circular(PosTokens.pillRadius);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        PosTokens.screenPadding,
        0,
        PosTokens.screenPadding,
        12,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: pillRadius,
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.42),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: AppColors.espressoCharcoal.withValues(
                          alpha: 0.22,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: AppColors.espressoCharcoal.withValues(
                          alpha: 0.08,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Material(
              color: pillBg,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: pillRadius,
                side: pillBorder,
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: hasItems ? onSummaryTap : null,
                        borderRadius: pillRadius,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: pillBadgeBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  LucideIcons.shoppingBag,
                                  size: 18,
                                  color: hasItems
                                      ? pillFg
                                      : pillFg.withValues(alpha: 0.45),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$itemCount item',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: pillSubtleFg,
                                        fontWeight: FontWeight.w500,
                                        height: 1.15,
                                      ),
                                    ),
                                    RMoneyText(
                                      totalAmount,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: pillFg,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (secondaryLabel != null &&
                        onSecondaryPressed != null) ...[
                      const SizedBox(width: 6),
                      RButton(
                        label: secondaryLabel,
                        variant: RButtonVariant.outlined,
                        isFullWidth: false,
                        borderRadius: PosTokens.pillRadius,
                        disabled: !hasItems,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: pillFg,
                          side: BorderSide(
                            color: pillFg.withValues(alpha: 0.28),
                          ),
                        ),
                        onPressed: onSecondaryPressed,
                      ),
                    ],
                    const SizedBox(width: 6),
                    RButton(
                      label: primaryLabel,
                      variant: RButtonVariant.primary,
                      isFullWidth: false,
                      borderRadius: PosTokens.pillRadius,
                      isLoading: isLoading,
                      disabled: !hasItems,
                      onPressed: onPrimaryPressed,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
