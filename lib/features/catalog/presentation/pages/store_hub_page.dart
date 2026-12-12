import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/core/theme/theme_mode_provider.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/providers/pin_lock_notifier.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/catalog_management_page.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Centralized back-office and settings hub opened from the Cashier top-right
/// Settings button, keeping the main POS screen free of navigation clutter.
class StoreHubPage extends ConsumerWidget {
  const StoreHubPage({super.key});

  void _showComingSoon(BuildContext context, String featureName) {
    RToast.show(
      context,
      message: 'Fitur $featureName lagi disiapin nih, nantikan ya!',
      tone: RToastTone.info,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final session = ref.watch(
      activeLocalAccountProvider.select((async) => async.asData?.value),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Menu & Pengaturan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PosTokens.screenPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RCard(
                    variant: RCardVariant.tonal,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colorScheme.secondary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            LucideIcons.store,
                            size: 22,
                            color: colorScheme.onSecondary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session?.tenant.storeName ?? 'Redneck POS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  const RBadge(
                                    label: 'Mode Lite • Lokal',
                                    tone: RBadgeTone.teal,
                                    size: RBadgeSize.small,
                                    showDot: true,
                                  ),
                                  RBadge(
                                    label: session != null
                                        ? '${session.outlet.name} • ${session.device.deviceCode}'
                                        : 'Outlet Utama • K1',
                                    tone: RBadgeTone.neutral,
                                    size: RBadgeSize.small,
                                    variant: RBadgeVariant.outlined,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'OPERASIONAL & MANAJEMEN',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: RCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          RListTile(
                            key: const ValueKey('hub_catalog_management_tile'),
                            leading: const Icon(LucideIcons.utensils),
                            title: 'Kelola Menu & Add-On',
                            subtitle: 'Kategori, item menu, varian, dan master add-on',
                            trailing: const RBadge(
                              label: 'Mock',
                              tone: RBadgeTone.warning,
                              size: RBadgeSize.small,
                            ),
                            showChevron: true,
                            showDivider: true,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CatalogManagementPage(),
                                ),
                              );
                            },
                          ),
                          RListTile(
                            leading: const Icon(LucideIcons.chartColumn),
                            title: 'Ringkasan & Laporan',
                            subtitle:
                                'Omzet harian, metode bayar, dan menu terlaris',
                            trailing: const RBadge(
                              label: 'Segera',
                              tone: RBadgeTone.neutral,
                              size: RBadgeSize.small,
                            ),
                            showDivider: true,
                            onTap: () =>
                                _showComingSoon(context, 'Ringkasan & Laporan'),
                          ),
                          RListTile(
                            leading: const Icon(LucideIcons.package),
                            title: 'Stok & Ledger',
                            subtitle:
                                'Pantau sisa stok menu dan riwayat pergerakan',
                            trailing: const RBadge(
                              label: 'Segera',
                              tone: RBadgeTone.neutral,
                              size: RBadgeSize.small,
                            ),
                            showDivider: true,
                            onTap: () =>
                                _showComingSoon(context, 'Stok & Ledger'),
                          ),
                          RListTile(
                            leading: const Icon(LucideIcons.printer),
                            title: 'Printer Struk',
                            subtitle: 'Pengaturan printer thermal Bluetooth',
                            trailing: const RBadge(
                              label: 'Segera',
                              tone: RBadgeTone.neutral,
                              size: RBadgeSize.small,
                            ),
                            onTap: () =>
                                _showComingSoon(context, 'Printer Struk'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'TAMPILAN & KEAMANAN',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: RCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: RSwitch(
                              key: const ValueKey('hub_theme_switch'),
                              value: isDark,
                              leading: Icon(
                                isDark ? LucideIcons.moon : LucideIcons.sun,
                                size: 20,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              label: 'Tema Gelap',
                              subtitle: isDark
                                  ? 'Tampilan Deep Espresso aktif'
                                  : 'Tampilan Warm Alabaster aktif',
                              onChanged: (_) =>
                                  ref.read(themeModeProvider.notifier).toggle(),
                            ),
                          ),
                          Divider(
                            height: 1,
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          RListTile(
                            key: const ValueKey('hub_lock_cashier_tile'),
                            leading: Icon(
                              LucideIcons.lock,
                              color: colorScheme.primary,
                            ),
                            title: 'Kunci Kasir',
                            subtitle: 'Balik ke layar PIN — tenang, data tokomu tetap aman',
                            showChevron: true,
                            onTap: () {
                              ref
                                  .read(pinLockNotifierProvider.notifier)
                                  .lockSession();
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PinLockPage(),
                                ),
                                (route) => false,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
