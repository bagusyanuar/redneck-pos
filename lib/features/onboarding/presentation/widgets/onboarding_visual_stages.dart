import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';

/// Shared visual stage container for onboarding slides.
///
/// Renders [imageAsset] when provided; otherwise displays the custom interactive
/// tactile [placeholder] scene so real artwork can drop in without layout rework.
class OnboardingStageFrame extends StatelessWidget {
  const OnboardingStageFrame({
    required this.placeholder,
    this.imageAsset,
    this.height = 256,
    super.key,
  });

  final Widget placeholder;
  final String? imageAsset;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLow.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft ambient organic blobs behind the visual stage.
          Positioned(
            top: -42,
            right: -28,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    colorScheme.primary.withValues(alpha: isDark ? 0.16 : 0.11),
                    colorScheme.surface.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -48,
            left: -24,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.openBillAmber.withValues(
                      alpha: isDark ? 0.12 : 0.09,
                    ),
                    colorScheme.surface.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          if (imageAsset != null)
            Image.asset(imageAsset!, fit: BoxFit.cover)
          else
            Padding(padding: const EdgeInsets.all(16), child: placeholder),
        ],
      ),
    );
  }
}

/// Slide 1 placeholder: tactile offline thermal receipt + floating saved stamp.
class OfflineReceiptStage extends StatelessWidget {
  const OfflineReceiptStage({required this.ambientAnimation, super.key});

  final Animation<double> ambientAnimation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: ambientAnimation,
      builder: (context, _) {
        final floatDy = math.sin(ambientAnimation.value * math.pi * 2) * 4.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: -0.025,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 272),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.espressoCharcoal.withValues(
                          alpha: isDark ? 0.34 : 0.08,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'KEDAI KOPI SENJA',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '#K1-042',
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _DashedDivider(color: colorScheme.outlineVariant),
                      const SizedBox(height: 10),
                      const _ReceiptLine(
                        item: '2x Es Kopi Susu Aren',
                        amount: 44000,
                      ),
                      const SizedBox(height: 6),
                      const _ReceiptLine(
                        item: '1x Croissant Butter',
                        amount: 28000,
                      ),
                      const SizedBox(height: 10),
                      _DashedDivider(color: colorScheme.outlineVariant),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          RMoneyText(
                            72000,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 6,
              bottom: 10 + floatDy,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.paidEmerald,
                  borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.paidEmerald.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.wifiOff,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tersimpan Offline',
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Slide 2 placeholder: layered Dine-in Open Bill & Takeaway kitchen-note cards.
class DineInTakeawayStage extends StatelessWidget {
  const DineInTakeawayStage({required this.ambientAnimation, super.key});

  final Animation<double> ambientAnimation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: ambientAnimation,
      builder: (context, _) {
        final floatDy = math.sin(ambientAnimation.value * math.pi * 2) * 3.5;

        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 10,
              left: 8,
              child: Transform.rotate(
                angle: -0.032,
                child: Container(
                  width: 224,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? colorScheme.surfaceContainer
                        : colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.espressoCharcoal.withValues(
                          alpha: isDark ? 0.28 : 0.06,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          RBadge(
                            label: 'Dine-In',
                            tone: RBadgeTone.info,
                            size: RBadgeSize.small,
                          ),
                          RBadge(
                            label: 'Open Bill',
                            tone: RBadgeTone.warning,
                            size: RBadgeSize.small,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Meja 04 • 3 Item',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      RMoneyText(
                        128000,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 10 - floatDy,
              right: 8,
              child: Transform.rotate(
                angle: 0.022,
                child: Container(
                  width: 234,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.espressoCharcoal.withValues(
                          alpha: isDark ? 0.36 : 0.10,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Flexible(
                            child: RBadge(
                              label: 'Takeaway',
                              tone: RBadgeTone.teal,
                              size: RBadgeSize.small,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '#19',
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Matcha Latte (L)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Note: Less sugar • Tanpa es',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Slide 3 placeholder: Lite local node bridging to Pro cloud sync & revenue.
class GrowthSyncStage extends StatelessWidget {
  const GrowthSyncStage({required this.ambientAnimation, super.key});

  final Animation<double> ambientAnimation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: ambientAnimation,
      builder: (context, _) {
        final floatDy = math.sin(ambientAnimation.value * math.pi * 2) * 3.5;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(
                        alpha: isDark ? 0.28 : 0.06,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: colorScheme.secondary,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        LucideIcons.store,
                        size: 15,
                        color: colorScheme.onSecondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Mode Lite • Lokal',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            '1 HP • Rp 0 Biaya Server',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: _SyncPulseDots(progress: ambientAnimation.value),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Transform.translate(
                offset: Offset(0, floatDy),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.espressoCharcoal.withValues(
                            alpha: isDark ? 0.34 : 0.09,
                          ),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: RBadge(
                                  label: 'Pro • Cloud Sync',
                                  tone: RBadgeTone.success,
                                  size: RBadgeSize.small,
                                  showDot: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              LucideIcons.cloudUpload,
                              size: 16,
                              color: AppColors.paidEmerald,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Omzet Hari Ini',
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(
                              child: RMoneyText(
                                2450000,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const RBadge(
                              label: '+18%',
                              tone: RBadgeTone.success,
                              size: RBadgeSize.small,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.item, required this.amount});

  final String item;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            item,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurface),
          ),
        ),
        const SizedBox(width: 8),
        RMoneyText(
          amount,
          style: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 5.0;
        const dashGap = 4.0;
        final dashCount = (constraints.maxWidth / (dashWidth + dashGap))
            .floor()
            .clamp(4, 60);

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            dashCount,
            (_) => SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            ),
          ),
        );
      },
    );
  }
}

class _SyncPulseDots extends StatelessWidget {
  const _SyncPulseDots({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final phase = (progress - index * 0.18) % 1.0;
        final intensity = (0.35 + 0.65 * math.sin(phase * math.pi).abs()).clamp(
          0.3,
          1.0,
        );
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(
              colorScheme.primary,
              AppColors.paidEmerald,
              index / 2,
            )?.withValues(alpha: intensity),
          ),
        );
      }),
    );
  }
}
