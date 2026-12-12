import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/domain/entities/local_account_session.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/providers/pin_lock_notifier.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/auth_header_section.dart';
import 'package:redneck_pos/features/onboarding/presentation/pages/pos_placeholder_page.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Displays the one-time Local Recovery Key (`RDN-XXXX-XXXX`) during initial
/// setup (performing atomic SQLite commit upon acknowledgment) or after PIN
/// recovery key rotation.
class RecoveryKeyPage extends ConsumerStatefulWidget {
  const RecoveryKeyPage.initialSetup({
    required SetupDraft this.draft,
    super.key,
  }) : rotatedRecoveryKey = null,
       rotatedSession = null;

  const RecoveryKeyPage.rotatedKey({
    required String this.rotatedRecoveryKey,
    required LocalAccountSession this.rotatedSession,
    super.key,
  }) : draft = null;

  final SetupDraft? draft;
  final String? rotatedRecoveryKey;
  final LocalAccountSession? rotatedSession;

  String get displayKey => draft?.recoveryKey ?? rotatedRecoveryKey!;
  bool get isInitialSetup => draft != null;

  @override
  ConsumerState<RecoveryKeyPage> createState() => _RecoveryKeyPageState();
}

class _RecoveryKeyPageState extends ConsumerState<RecoveryKeyPage> {
  bool _hasAcknowledged = false;
  bool _isSubmitting = false;

  Future<void> _copyRecoveryKey() async {
    await Clipboard.setData(ClipboardData(text: widget.displayKey));
    if (!mounted) return;
    RToast.success(context, 'Kode pemulihan berhasil disalin.');
  }

  Future<void> _handleConfirmAndEnter() async {
    if (!_hasAcknowledged || _isSubmitting) return;

    if (!widget.isInitialSetup) {
      ref
          .read(pinLockNotifierProvider.notifier)
          .unlockWithSession(widget.rotatedSession!);
      _goToPosHome();
      return;
    }

    setState(() => _isSubmitting = true);
    final commitUseCase = ref.read(commitLocalSetupUseCaseProvider);
    final result = await commitUseCase(
      draft: widget.draft!,
      hasAcknowledgedRecoveryKey: _hasAcknowledged,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    result.fold(
      onSuccess: (session) {
        ref.read(pinLockNotifierProvider.notifier).unlockWithSession(session);
        _goToPosHome();
      },
      onError: (failure) {
        RToast.error(context, failure.message);
      },
    );
  }

  void _goToPosHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const PosPlaceholderPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return PopScope(
      canPop: widget.isInitialSetup && !_isSubmitting,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding * 1.25,
                    PosTokens.screenPadding,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          AuthHeaderSection(
                            icon: LucideIcons.keyRound,
                            badge: RBadge(
                              label: widget.isInitialSetup
                                  ? 'Simpan Sekali Saja'
                                  : 'Kode Pemulihan Baru',
                              tone: RBadgeTone.warning,
                              showDot: true,
                            ),
                            title: widget.isInitialSetup
                                ? 'Catat Kode Pemulihan Lokal'
                                : 'Simpan Kode Pemulihan Baru',
                            subtitle: widget.isInitialSetup
                                ? 'Kode ini satu-satunya cara mereset PIN saat lupa karena akun Lite berjalan 100% offline tanpa email.'
                                : 'PIN berhasil diperbarui dan kode lama sudah hangus. Catat kode baru ini untuk cadangan berikutnya.',
                          ),
                          const SizedBox(height: 24),
                          RepaintBoundary(
                            child: RCard(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'KODE PEMULIHAN TOKO',
                                    textAlign: TextAlign.center,
                                    style: textTheme.labelSmall?.copyWith(
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondary,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: SelectableText(
                                      widget.displayKey,
                                      key: const ValueKey('recovery_key_text'),
                                      textAlign: TextAlign.center,
                                      style: textTheme.headlineSmall?.copyWith(
                                        color: colorScheme.onSecondary,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.6,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  RButton(
                                    key: const ValueKey(
                                      'copy_recovery_key_button',
                                    ),
                                    label: 'Salin Kode',
                                    variant: RButtonVariant.tonal,
                                    leading: const Icon(
                                      LucideIcons.copy,
                                      size: 18,
                                    ),
                                    onPressed: _copyRecoveryKey,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          RCard(
                            variant: RCardVariant.tonal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: RCheckbox(
                              key: const ValueKey('acknowledge_key_checkbox'),
                              value: _hasAcknowledged,
                              onChanged: _isSubmitting
                                  ? null
                                  : (checked) {
                                      setState(() {
                                        _hasAcknowledged = checked ?? false;
                                      });
                                    },
                              label: 'Saya sudah mencatat atau menyimpan kode pemulihan ini di tempat aman.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PosTokens.screenPadding * 1.25,
                  8,
                  PosTokens.screenPadding * 1.25,
                  PosTokens.screenPadding * 1.25,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: RButton(
                      key: const ValueKey('enter_pos_button'),
                      label: 'Masuk ke Kasir',
                      size: RButtonSize.large,
                      borderRadius: 16,
                      disabled: !_hasAcknowledged,
                      isLoading: _isSubmitting,
                      leading: const Icon(LucideIcons.check, size: 18),
                      onPressed: _handleConfirmAndEnter,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
