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

/// Editorial onboarding slide with GPU-cached parallax depth and zero `saveLayer`
/// rebuild overhead during [PageView] swipes.
class OnboardingSlideCard extends StatelessWidget {
  const OnboardingSlideCard({
    required this.slide,
    required this.pageController,
    required this.index,
    this.fallbackPage = 0.0,
    super.key,
  });

  final OnboardingSlideData slide;
  final PageController pageController;
  final int index;
  final double fallbackPage;

  double _resolveOffset() {
    final currentPage =
        pageController.hasClients && pageController.position.haveDimensions
        ? (pageController.page ?? fallbackPage)
        : fallbackPage;
    return currentPage - index;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final stageHeight = (screenHeight * 0.34).clamp(236.0, 280.0);

    final cachedStage = RepaintBoundary(
      child: OnboardingStageFrame(
        height: stageHeight,
        imageAsset: slide.imageAsset,
        placeholder: slide.stageBuilder(context),
      ),
    );

    final cachedText = RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: PosTokens.screenPadding * 1.25,
          vertical: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedBuilder(
              animation: pageController,
              child: cachedStage,
              builder: (context, child) {
                final pageOffset = _resolveOffset();
                final stageScale =
                    1.0 - (pageOffset.abs().clamp(0.0, 1.0) * 0.05);
                return Transform.translate(
                  offset: Offset(pageOffset * 26, 0),
                  child: Transform.scale(scale: stageScale, child: child),
                );
              },
            ),
            const SizedBox(height: 28),
            AnimatedBuilder(
              animation: pageController,
              child: cachedText,
              builder: (context, child) {
                final pageOffset = _resolveOffset();
                return Transform.translate(
                  offset: Offset(pageOffset * 12, 0),
                  child: child,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
