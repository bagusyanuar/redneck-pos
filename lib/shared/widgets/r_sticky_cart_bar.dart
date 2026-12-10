import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// Mobile-first sticky bottom cart bar for one-handed smartphone checkout.
///
/// Displays total item count, [RMoneyText] grand total, an optional secondary
/// action (e.g. "Simpan Bill"), and a primary CTA (e.g. "Bayar").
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
    const topRadius = BorderRadius.vertical(
      top: Radius.circular(PosTokens.cardRadius),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: topRadius,
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.espressoCharcoal.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
                BoxShadow(
                  color: AppColors.espressoCharcoal.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, -1),
                ),
              ],
      ),
      child: Material(
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: topRadius,
          side: isDark
              ? BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.18),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PosTokens.screenPadding,
              12,
              PosTokens.screenPadding,
              12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: hasItems ? onSummaryTap : null,
                    borderRadius: BorderRadius.circular(
                      PosTokens.controlRadiusMedium,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: hasItems
                                  ? colorScheme.primaryContainer
                                  : colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(
                                PosTokens.controlRadiusMedium,
                              ),
                            ),
                            child: Icon(
                              LucideIcons.shoppingBag,
                              size: 18,
                              color: hasItems
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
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
                                  style: textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                RMoneyText(
                                  totalAmount,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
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
                if (secondaryLabel != null && onSecondaryPressed != null) ...[
                  const SizedBox(width: 8),
                  RButton(
                    label: secondaryLabel,
                    variant: RButtonVariant.outlined,
                    isFullWidth: false,
                    disabled: !hasItems,
                    onPressed: onSecondaryPressed,
                  ),
                ],
                const SizedBox(width: 8),
                RButton(
                  label: primaryLabel,
                  variant: RButtonVariant.primary,
                  isFullWidth: false,
                  isLoading: isLoading,
                  disabled: !hasItems,
                  onPressed: onPrimaryPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
