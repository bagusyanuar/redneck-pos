import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/pos_placeholder_page.dart';
import 'package:redneck_pos/features/onboarding/presentation/widgets/onboarding_page_indicator.dart';
import 'package:redneck_pos/features/onboarding/presentation/widgets/onboarding_slide_card.dart';
import 'package:redneck_pos/features/onboarding/presentation/widgets/onboarding_visual_stages.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';

/// Multi-slide onboarding introducing Redneck POS with parallax transitions
/// and tactile F&B visual stage placeholders.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _ambientController;
  late final List<OnboardingSlideData> _slides;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _slides = [
      OnboardingSlideData(
        eyebrow: 'Offline-First',
        title: 'Kasir Cepat, Tetap Jalan Tanpa Internet',
        description: 'Antrean tetap lancar meski WiFi kedai sedang putus. Semua order tersimpan aman di perangkat dan siap dipakai kapan saja.',
        stageBuilder: (_) =>
            OfflineReceiptStage(ambientAnimation: _ambientController),
      ),
      OnboardingSlideData(
        eyebrow: 'Dine-In & Takeaway',
        title: 'Pesanan Meja & Bungkus Lebih Rapi',
        description: 'Kelola open bill meja, bungkus, varian menu, hingga catatan dapur seperti less sugar atau tanpa es dalam satu genggaman.',
        stageBuilder: (_) =>
            DineInTakeawayStage(ambientAnimation: _ambientController),
      ),
      OnboardingSlideData(
        eyebrow: 'Siap Naik Kelas',
        title: 'Mulai Gratis, Tumbuh ke Cloud',
        description: 'Jalankan langsung di satu HP tanpa biaya server. Kapan pun usaha berkembang, data siap disinkronkan ke cloud tanpa mulai ulang.',
        stageBuilder: (_) =>
            GrowthSyncStage(ambientAnimation: _ambientController),
      ),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  bool get _isLastSlide => _currentIndex == _slides.length - 1;

  void _handleNext() {
    if (_isLastSlide) {
      _completeOnboarding();
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  void _completeOnboarding() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, _, _) => const PosPlaceholderPage(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final stepLabel = '0${_currentIndex + 1} / 0${_slides.length}';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PosTokens.screenPadding * 1.25,
                10,
                PosTokens.screenPadding,
                0,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.utensils,
                          size: 13,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          stepLabel,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: _isLastSlide ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: IgnorePointer(
                      ignoring: _isLastSlide,
                      child: RButton(
                        label: 'Lewati',
                        variant: RButtonVariant.text,
                        size: RButtonSize.small,
                        isFullWidth: false,
                        onPressed: _completeOnboarding,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      final page =
                          _pageController.hasClients &&
                              _pageController.position.haveDimensions
                          ? (_pageController.page ?? _currentIndex.toDouble())
                          : _currentIndex.toDouble();
                      return OnboardingSlideCard(
                        slide: _slides[index],
                        pageOffset: page - index,
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PosTokens.screenPadding * 1.25,
                8,
                PosTokens.screenPadding * 1.25,
                PosTokens.screenPadding * 1.25,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OnboardingPageIndicator(
                    count: _slides.length,
                    currentIndex: _currentIndex,
                  ),
                  const SizedBox(height: 18),
                  RButton(
                    size: RButtonSize.large,
                    borderRadius: 16,
                    onPressed: _handleNext,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.2),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Row(
                        key: ValueKey<bool>(_isLastSlide),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_isLastSlide ? 'Mulai Sekarang' : 'Lanjut'),
                          const SizedBox(width: 8),
                          Icon(
                            _isLastSlide
                                ? LucideIcons.check
                                : LucideIcons.arrowRight,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
