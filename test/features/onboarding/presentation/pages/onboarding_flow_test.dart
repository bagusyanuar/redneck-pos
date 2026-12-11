import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/pos_placeholder_page.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/splash_page.dart';

Widget _buildTestApp({required Widget home}) {
  return ProviderScope(
    child: Consumer(
      builder: (context, ref, _) {
        final mode = ref.watch(themeModeProvider);
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: home,
        );
      },
    ),
  );
}

void main() {
  group('SplashPage', () {
    testWidgets('uses light theme by default and navigates to OnboardingPage', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildTestApp(
          home: const SplashPage(splashDuration: Duration(milliseconds: 100)),
        ),
      );

      final splashContext = tester.element(find.byType(SplashPage));
      expect(Theme.of(splashContext).brightness, Brightness.light);
      expect(find.text('Redneck POS'), findsOneWidget);

      final splashCenterX = tester.getCenter(find.byType(SplashPage)).dx;
      final titleCenterX = tester.getCenter(find.text('Redneck POS')).dx;
      expect(titleCenterX, moreOrLessEquals(splashCenterX, epsilon: 1.0));

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(OnboardingPage), findsOneWidget);
    });
  });

  group('OnboardingPage', () {
    testWidgets('advances through all slides to PosPlaceholderPage', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(home: const OnboardingPage()));

      expect(
        find.text('Kasir Cepat, Tetap Jalan Tanpa Internet'),
        findsOneWidget,
      );
      expect(find.text('Tersimpan Offline'), findsOneWidget);
      expect(find.text('01 / 03'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('Pesanan Meja & Bungkus Lebih Rapi'), findsOneWidget);
      expect(find.text('02 / 03'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('Mulai Gratis, Tumbuh ke Cloud'), findsOneWidget);
      expect(find.text('Mulai Sekarang'), findsOneWidget);
      expect(find.text('03 / 03'), findsOneWidget);

      await tester.tap(find.text('Mulai Sekarang'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(PosPlaceholderPage), findsOneWidget);
      expect(find.text('Onboarding Selesai!'), findsOneWidget);
    });

    testWidgets('Lewati skips straight to PosPlaceholderPage', (tester) async {
      await tester.pumpWidget(_buildTestApp(home: const OnboardingPage()));

      await tester.tap(find.text('Lewati'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(PosPlaceholderPage), findsOneWidget);
    });
  });

  group('PosPlaceholderPage', () {
    testWidgets('toggles light/dark theme and restarts onboarding', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(home: const PosPlaceholderPage()));

      final initialContext = tester.element(find.byType(PosPlaceholderPage));
      expect(Theme.of(initialContext).brightness, Brightness.light);

      await tester.tap(find.byTooltip('Gunakan Tema Gelap'));
      await tester.pumpAndSettle();

      final darkContext = tester.element(find.byType(PosPlaceholderPage));
      expect(Theme.of(darkContext).brightness, Brightness.dark);

      await tester.ensureVisible(find.text('Ulangi Onboarding'));
      await tester.tap(find.text('Ulangi Onboarding'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.byType(OnboardingPage), findsOneWidget);
    });
  });
}
