import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/main.dart';

void main() {
  testWidgets(
    'RedneckPosApp boots into SplashPage and reaches OnboardingPage',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: RedneckPosApp()));

      expect(find.text('Redneck POS'), findsOneWidget);
      expect(find.text('Kasir F&B Offline-First untuk UMKM'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.text('Kasir Cepat, Tetap Jalan Tanpa Internet'),
        findsOneWidget,
      );
    },
  );
}
