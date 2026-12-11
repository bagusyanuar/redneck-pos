import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/onboarding/presentation/widgets/onboarding_visual_stages.dart';

/// Content model for a single onboarding slide.
class OnboardingSlideData {
  const OnboardingSlideData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.stageBuilder,
    this.imageAsset,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget Function(BuildContext context) stageBuilder;

  /// Optional illustration asset path to replace the placeholder visual stage.
  final String? imageAsset;
}

/// Editorial onboarding slide with interactive parallax depth and scroll safety.
class OnboardingSlideCard extends StatelessWidget {
  const OnboardingSlideCard({
    required this.slide,
    required this.pageOffset,
    super.key,
  });

  final OnboardingSlideData slide;

  /// Relative page distance from the viewport center (`currentPage - index`).
  final double pageOffset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final clampedDistance = pageOffset.abs().clamp(0.0, 1.0);
    final stageScale = 1.0 - (clampedDistance * 0.06);
    final textOpacity = (1.0 - clampedDistance * 1.25).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageHeight = (constraints.maxHeight * 0.52).clamp(240.0, 280.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: PosTokens.screenPadding * 1.25,
            vertical: 8,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 16).clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: Offset(pageOffset * 28, 0),
                  child: Transform.scale(
                    scale: stageScale,
                    child: OnboardingStageFrame(
                      height: stageHeight,
                      imageAsset: slide.imageAsset,
                      placeholder: slide.stageBuilder(context),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Opacity(
                  opacity: textOpacity,
                  child: Transform.translate(
                    offset: Offset(pageOffset * 14, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.eyebrow.toUpperCase(),
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          slide.title,
                          style: textTheme.headlineMedium?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                            height: 1.16,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          slide.description,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 15,
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
