import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/providers/pin_lock_notifier.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';

/// Temporary POS home destination displaying the configured store identity and
/// supporting non-destructive session locking back to [PinLockPage].
class PosPlaceholderPage extends ConsumerWidget {
  const PosPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final session = ref.watch(activeLocalAccountProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(session?.tenant.storeName ?? 'Redneck POS'),
        actions: [
          IconButton(
            tooltip: 'Kunci Kasir',
            onPressed: () {
              ref.read(pinLockNotifierProvider.notifier).lockSession();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const PinLockPage()),
              );
            },
            icon: const Icon(LucideIcons.lock, size: 20),
          ),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  const RBadge(
                    label: 'Kasir Aktif • Mode Lite',
                    tone: RBadgeTone.success,
                    size: RBadgeSize.large,
                    showDot: true,
                  ),
                  if (session != null)
                    RBadge(
                      label:
                          '${session.outlet.name} • ${session.device.deviceCode}',
                      tone: RBadgeTone.neutral,
                      size: RBadgeSize.large,
                      variant: RBadgeVariant.outlined,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              REmptyState(
                icon: LucideIcons.utensils,
                title: session != null
                    ? 'Selamat Datang, ${session.owner.name}!'
                    : 'Onboarding Selesai!',
                description: session != null
                    ? 'Toko ${session.tenant.storeName} siap beroperasi 100% offline. Gunakan ikon gembok di kanan atas untuk mengunci layar kasir tanpa menghapus data lokal.'
                    : 'Ini halaman tujuan sementara. Pada fase berikutnya, layar ini akan digantikan oleh katalog menu & layar kasir utama.',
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
                        'Tema default memakai latar terang (Warm Alabaster). Kamu bisa coba tombol gembok untuk uji Lock PIN atau ikon matahari/bulan untuk switch tema.',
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
