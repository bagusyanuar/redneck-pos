import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/catalog/domain/entities/menu_item.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/menu_thumbnail.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// 2-column Cashier Grid card with a prominent top visual banner (photo slot
/// or warm centered monogram fallback), cart/sold-out overlay badge, and
/// tabular price footer.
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isInCart = cartQuantity > 0 && item.isAvailable;
    final hasPriceRange = item.hasVariants && item.minPrice != item.maxPrice;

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
        child: SizedBox(
          height: 210,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CardHeroBanner(
                item: item,
                isInCart: isInCart,
                cartQuantity: cartQuantity,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      const Spacer(),
                      Row(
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardHeroBanner extends StatelessWidget {
  const _CardHeroBanner({
    required this.item,
    required this.isInCart,
    required this.cartQuantity,
  });

  final MenuItem item;
  final bool isInCart;
  final int cartQuantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final (bg, fg) = MenuThumbnail.colorsFor(item.monogramTone, isDark);

    return SizedBox(
      height: 136,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: item.isAvailable ? 1.0 : 0.55,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    bg,
                    fg.withValues(alpha: isDark ? 0.28 : 0.20),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: colorScheme.outlineVariant.withValues(
                      alpha: isDark ? 0.20 : 0.30,
                    ),
                  ),
                ),
              ),
              child: Center(
                child: item.hasMockPhoto
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color:
                                  (isDark
                                          ? colorScheme.surfaceContainerHighest
                                          : colorScheme.surfaceContainerLowest)
                                      .withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.camera,
                              size: 18,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            MenuThumbnail.initialsFor(item.name),
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: fg,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        MenuThumbnail.initialsFor(item.name),
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: fg,
                        ),
                      ),
              ),
            ),
          ),
          if (!item.isAvailable || isInCart)
            Positioned(
              top: 8,
              right: 8,
              child: !item.isAvailable
                  ? const RBadge(
                      label: 'Habis',
                      tone: RBadgeTone.error,
                      variant: RBadgeVariant.solid,
                      size: RBadgeSize.small,
                    )
                  : RBadge(
                      label: '${cartQuantity}x',
                      tone: RBadgeTone.primary,
                      variant: RBadgeVariant.solid,
                      size: RBadgeSize.small,
                    ),
            ),
        ],
      ),
    );
  }
}
