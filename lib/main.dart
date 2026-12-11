import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/splash_page.dart';

void main() {
  runApp(const ProviderScope(child: RedneckPosApp()));
}

/// Root application widget configuring Riverpod scope, themes, and entry route.
class RedneckPosApp extends ConsumerWidget {
  const RedneckPosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Redneck POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const SplashPage(),
    );
  }
}
