import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/presentation/pages/pin_recovery_page.dart';
import 'package:redneck_pos/features/auth/presentation/pages/store_setup_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/providers/pin_lock_notifier.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/pin_entry_section.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/pos_placeholder_page.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_skeleton.dart';

/// Daily offline Owner PIN lock screen displaying the saved Store Name and
/// a thumb-zone [RNumpad] with persisted 5-attempt brute-force cooldown.
class PinLockPage extends ConsumerStatefulWidget {
  const PinLockPage({super.key});

  @override
  ConsumerState<PinLockPage> createState() => _PinLockPageState();
}

class _PinLockPageState extends ConsumerState<PinLockPage> {
  String _pin = '';
  bool _syncedInitialLock = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final session = ref.read(activeLocalAccountProvider).asData?.value;
      if (session != null && !_syncedInitialLock) {
        _syncedInitialLock = true;
        ref
            .read(pinLockNotifierProvider.notifier)
            .syncPersistedLockState(session);
      }
    });
  }

  Future<void> _onDigit(String digit) async {
    final lockState = ref.read(pinLockNotifierProvider);
    if (lockState.isVerifying || lockState.isLockedOut || _pin.length >= 6) {
      return;
    }

    final nextPin = '$_pin$digit';
    ref.read(pinLockNotifierProvider.notifier).clearError();
    setState(() {
      _pin = nextPin;
    });

    if (nextPin.length == 6) {
      final unlocked = await ref
          .read(pinLockNotifierProvider.notifier)
          .submitPin(nextPin);
      if (!mounted) return;
      if (unlocked) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const PosPlaceholderPage()),
        );
      } else {
        setState(() {
          _pin = '';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    ref.read(pinLockNotifierProvider.notifier).clearError();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  void _onClear() {
    ref.read(pinLockNotifierProvider.notifier).clearError();
    setState(() {
      _pin = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<LocalAccountSession?>>(activeLocalAccountProvider, (
      _,
      next,
    ) {
      final session = next.asData?.value;
      if (session != null && !_syncedInitialLock) {
        _syncedInitialLock = true;
        ref
            .read(pinLockNotifierProvider.notifier)
            .syncPersistedLockState(session);
      }
    });

    final accountAsync = ref.watch(activeLocalAccountProvider);
    final lockState = ref.watch(pinLockNotifierProvider);

    return Scaffold(
      body: SafeArea(
        child: accountAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(PosTokens.screenPadding * 1.5),
              child: RSkeletonCard(),
            ),
          ),
          error: (error, _) => REmptyState(
            icon: LucideIcons.triangleAlert,
            title: 'Gagal Memuat Akun Lokal',
            description: error.toString(),
            actionLabel: 'Coba Lagi',
            onAction: () => ref.invalidate(activeLocalAccountProvider),
          ),
          data: (session) {
            if (session == null) {
              return REmptyState(
                icon: LucideIcons.store,
                title: 'Toko Belum Disiapkan',
                description: 'Profil toko lokal belum ditemukan. Mulai setup singkat untuk memakai kasir.',
                actionLabel: 'Setup Toko',
                onAction: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const StoreSetupPage(),
                    ),
                  );
                },
              );
            }

            return _PinLockContent(
              session: session,
              pin: _pin,
              lockState: lockState,
              onDigit: _onDigit,
              onBackspace: _onBackspace,
              onClear: _onClear,
              onForgotPin: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PinRecoveryPage(),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PinLockContent extends StatelessWidget {
  const _PinLockContent({
    required this.session,
    required this.pin,
    required this.lockState,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onForgotPin,
  });

  final LocalAccountSession session;
  final String pin;
  final PinLockState lockState;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onForgotPin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeight = constraints.maxHeight < 660;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            PosTokens.screenPadding * 1.25,
            16,
            PosTokens.screenPadding * 1.25,
            PosTokens.screenPadding * 1.25,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  constraints.maxHeight - (PosTokens.screenPadding * 1.25 + 16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: colorScheme.secondary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        LucideIcons.lockKeyhole,
                        size: 26,
                        color: colorScheme.onSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      session.tenant.storeName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        const RBadge(
                          label: 'Mode Lite • Lokal',
                          tone: RBadgeTone.teal,
                          showDot: true,
                        ),
                        RBadge(
                          label: session.owner.name,
                          tone: RBadgeTone.neutral,
                          variant: RBadgeVariant.outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Masukkan 6 digit PIN untuk membuka kasir',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PinEntrySection(
                      pin: pin,
                      onDigit: onDigit,
                      onBackspace: onBackspace,
                      onClear: onClear,
                      errorMessage: lockState.errorMessage,
                      cooldownSeconds: lockState.cooldownSeconds,
                      shakeVersion: lockState.shakeVersion,
                      enabled: !lockState.isVerifying,
                      numpadKeyHeight: isCompactHeight ? 48.0 : 56.0,
                    ),
                    const SizedBox(height: 8),
                    RButton(
                      key: const ValueKey('forgot_pin_button'),
                      label: 'Lupa PIN?',
                      variant: RButtonVariant.text,
                      size: RButtonSize.small,
                      isFullWidth: false,
                      onPressed: onForgotPin,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
