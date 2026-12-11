import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';

/// Temporary destination page after onboarding before auth/POS screens are built.
class PosPlaceholderPage extends ConsumerWidget {
  const PosPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Redneck POS'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Gunakan Tema Terang' : 'Gunakan Tema Gelap',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PosTokens.screenPadding),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const RBadge(
                label: 'Dummy Page • Tahap Awal',
                tone: RBadgeTone.warning,
                size: RBadgeSize.large,
                showDot: true,
              ),
              const SizedBox(height: 8),
              REmptyState(
                icon: LucideIcons.utensils,
                title: 'Onboarding Selesai!',
                description: 'Ini halaman tujuan sementara. Pada fase berikutnya, layar ini akan digantikan oleh alur setup akun Hybrid & layar kasir utama.',
                actionLabel: 'Ulangi Onboarding',
                onAction: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const OnboardingPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              RCard(
                variant: RCardVariant.tonal,
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.info,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tema default memakai latar terang (Warm Alabaster). Kamu bisa coba tombol ikon matahari/bulan di kanan atas untuk menguji switch tema.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
