import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/catalog/presentation/pages/store_hub_page.dart';
import 'package:redneck_pos/features/catalog/presentation/widgets/cashier_app_bar.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Primary post-PIN Full-Focus Register screen.
///
/// Currently renders the finalized top navbar ([CashierAppBar]) paired with
/// an under-construction catalog body placeholder before populating the 2-column
/// menu grid with mock data in the next layout step.
class CashierCatalogPage extends ConsumerWidget {
  const CashierCatalogPage({super.key});

  void _openSettingsHub(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const StoreHubPage()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final session = ref.watch(
      activeLocalAccountProvider.select((async) => async.asData?.value),
    );
    final storeName = session?.tenant.storeName ?? 'Redneck POS';
    final outletLabel = session != null
        ? '${session.outlet.name} • ${session.device.deviceCode}'
        : 'Outlet Utama • K1';

    return Scaffold(
      appBar: CashierAppBar(
        storeName: storeName,
        outletLabel: outletLabel,
        onOpenBillsTap: () {
          RToast.show(
            context,
            message: 'Daftar Open Bill sedang disiapkan.',
            tone: RToastTone.info,
          );
        },
        onSettingsTap: () => _openSettingsHub(context),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PosTokens.screenPadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  const RBadge(
                    label: 'Under Construction',
                    tone: RBadgeTone.warning,
                    size: RBadgeSize.medium,
                    showDot: true,
                  ),
                  const SizedBox(height: 8),
                  REmptyState(
                    icon: LucideIcons.utensils,
                    title: 'Katalog Menu Sedang Disiapkan',
                    description: 'Top navbar kasir sudah aktif tanpa Bottom Navigation. Pada tahap berikutnya, area ini akan diisi kolom pencarian, filter kategori, dan grid menu 2 kolom.',
                    actionLabel: 'Buka Menu & Pengaturan',
                    onAction: () => _openSettingsHub(context),
                  ),
                  const SizedBox(height: 8),
                  RepaintBoundary(
                    child: RCard(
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
                              'Gunakan tombol Bill di kanan atas untuk pratinjau shortcut Open Bill, atau ikon gerigi untuk membuka Hub Pengaturan, Tema, dan Kunci Kasir.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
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
