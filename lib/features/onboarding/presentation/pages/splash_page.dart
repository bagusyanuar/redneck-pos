import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/onboarding_page.dart';

/// Initial brand splash screen with staggered entrance choreography and
/// local store state inspection before routing to [OnboardingPage] or [PinLockPage].
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({
    this.splashDuration = const Duration(milliseconds: 1800),
    super.key,
  });

  /// Minimum duration before navigating away from splash.
  final Duration splashDuration;

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _emblemScale;
  late final Animation<double> _emblemFade;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _footerFade;
  late final Animation<double> _progressValue;
  bool? _hasConfiguredAccount;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );

    _emblemScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.48, curve: Curves.easeOutBack),
      ),
    );
    _emblemFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );

    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 0.62, curve: Curves.easeOutCubic),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(_textFade);

    _footerFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.36, 0.72, curve: Curves.easeOut),
    );
    _progressValue = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 1.0, curve: Curves.easeInOutCubic),
    );

    _controller.forward();
    unawaited(_resolveStartupDestination());
  }

  Future<void> _resolveStartupDestination() async {
    final accountFuture = ref
        .read(authRepositoryProvider)
        .getActiveAccount()
        .then((result) => result.dataOrNull != null)
        .catchError((_) => false);

    final results = await Future.wait<Object?>([
      accountFuture,
      Future<void>.delayed(widget.splashDuration),
    ]);

    _hasConfiguredAccount = results[0] as bool? ?? false;
    _navigateNext();
  }

  void _navigateNext() {
    if (!mounted) return;
    final hasAccount = _hasConfiguredAccount ?? false;
    final Widget destination = hasAccount
        ? const PinLockPage()
        : const OnboardingPage();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft warm editorial ambient glow behind the centered brand mark.
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        colorScheme.primary.withValues(alpha: 0.10),
                        colorScheme.primaryContainer.withValues(alpha: 0.06),
                        colorScheme.surface.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.48, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(PosTokens.screenPadding * 1.5),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        FadeTransition(
                          opacity: _emblemFade,
                          child: ScaleTransition(
                            scale: _emblemScale,
                            child: _BrandEmblem(colorScheme: colorScheme),
                          ),
                        ),
                        const SizedBox(height: 24),
                        FadeTransition(
                          opacity: _textFade,
                          child: SlideTransition(
                            position: _textSlide,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Redneck POS',
                                  textAlign: TextAlign.center,
                                  style: textTheme.headlineMedium?.copyWith(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.7,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Kasir F&B Offline-First untuk UMKM',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: FadeTransition(
                      opacity: _footerFade,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 132,
                              height: 4,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  PosTokens.pillRadius,
                                ),
                                child: AnimatedBuilder(
                                  animation: _progressValue,
                                  builder: (context, _) {
                                    return Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ColoredBox(
                                          color: colorScheme
                                              .surfaceContainerHighest,
                                        ),
                                        FractionallySizedBox(
                                          alignment: Alignment.centerLeft,
                                          widthFactor: _progressValue.value
                                              .clamp(0.08, 1.0),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: colorScheme.primary,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    PosTokens.pillRadius,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Menyiapkan ruang kasir...',
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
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

class _BrandEmblem extends StatelessWidget {
  const _BrandEmblem({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: colorScheme.secondary,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: colorScheme.secondary.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            LucideIcons.utensils,
            size: 38,
            color: colorScheme.onSecondary,
          ),
        ),
        Positioned(
          right: -5,
          top: -5,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.surface, width: 3.5),
            ),
          ),
        ),
      ],
    );
  }
}
