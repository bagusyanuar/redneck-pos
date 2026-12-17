import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/constants/app_assets.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// Compact horizontal cashier menu card with a left square photo/placeholder
/// slot, concise item metadata, tabular price, and high-contrast circular
/// quick-add / cart-quantity indicator on the bottom-right.
class CashierMenuCard extends StatelessWidget {
  const CashierMenuCard({
    required this.item,
    required this.cartQuantity,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final MenuItem item;
  final int cartQuantity;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  String? _resolveSubtitle() {
    if (item.variants.isNotEmpty && item.modifierGroupIds.isNotEmpty) {
      return '${item.variants.length} varian • Add-on';
    }
    if (item.variants.isNotEmpty) {
      return item.variants.map((v) => v.name).join(' / ');
    }
    if (item.modifierGroupIds.isNotEmpty) {
      return 'Pilihan add-on';
    }
    final description = item.description?.trim();
    if (description != null && description.isNotEmpty) {
      return description;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.4);
    final contentHeight = 88.0 + ((textScale - 1.0) * 44.0);
    final isInCart = cartQuantity > 0 && item.isAvailable;
    final hasPriceRange = item.hasVariants && item.minPrice != item.maxPrice;
    final subtitle = _resolveSubtitle();

    return RCard(
      variant: isInCart ? RCardVariant.outlined : RCardVariant.elevated,
      borderSide: isInCart
          ? BorderSide(color: colorScheme.primary, width: 1.5)
          : null,
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('cashier_menu_card_${item.id}'),
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(PosTokens.cardRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: SizedBox(
            height: contentHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _CardThumbnail(isAvailable: item.isAvailable),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.18,
                              color: item.isAvailable
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                if (hasPriceRange)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Text(
                                      'Mulai',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                Flexible(
                                  child: RMoneyText(
                                    item.minPrice,
                                    style: textTheme.titleSmall?.copyWith(
                                      height: 1.15,
                                      fontWeight: FontWeight.w800,
                                      color: item.isAvailable
                                          ? colorScheme.primary
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _CardActionBadge(
                            key: ValueKey('cashier_card_action_${item.id}'),
                            isAvailable: item.isAvailable,
                            isInCart: isInCart,
                            cartQuantity: cartQuantity,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardThumbnail extends StatelessWidget {
  const _CardThumbnail({required this.isAvailable});

  final bool isAvailable;

  static const double _size = 88;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Opacity(
      opacity: isAvailable ? 1.0 : 0.48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusLarge),
        child: Container(
          width: _size,
          height: _size,
          color: colorScheme.surfaceContainerLow,
          child: Image.asset(
            AppAssets.menuPlaceholder,
            width: _size,
            height: _size,
            fit: BoxFit.cover,
            cacheWidth: 176,
            cacheHeight: 176,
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

class _CardActionBadge extends StatelessWidget {
  const _CardActionBadge({
    required this.isAvailable,
    required this.isInCart,
    required this.cartQuantity,
    super.key,
  });

  final bool isAvailable;
  final bool isInCart;
  final int cartQuantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    if (!isAvailable) {
      return const RBadge(
        label: 'Habis',
        tone: RBadgeTone.error,
        variant: RBadgeVariant.tonal,
        size: RBadgeSize.small,
      );
    }

    if (isInCart) {
      return Container(
        width: 36,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: colorScheme.primary,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${cartQuantity}x',
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    }

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: colorScheme.onSurface,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(LucideIcons.plus, size: 18, color: colorScheme.surface),
    );
  }
}
