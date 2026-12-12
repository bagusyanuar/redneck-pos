import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/presentation/pages/recovery_key_page.dart';
import 'package:redneck_pos/features/auth/presentation/providers/auth_providers.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/auth_header_section.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/pin_entry_section.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

enum _RecoveryStep { verifyKey, newPin, confirmNewPin }

/// Offline PIN recovery flow: verifies the saved Local Recovery Key, lets
/// the owner enter & confirm a new 6-digit PIN, and rotates the one-time
/// Recovery Key atomically.
class PinRecoveryPage extends ConsumerStatefulWidget {
  const PinRecoveryPage({super.key});

  @override
  ConsumerState<PinRecoveryPage> createState() => _PinRecoveryPageState();
}

class _PinRecoveryPageState extends ConsumerState<PinRecoveryPage> {
  final _keyController = TextEditingController();
  _RecoveryStep _step = _RecoveryStep.verifyKey;
  String _verifiedRecoveryKey = '';
  String _newPin = '';
  String _confirmPin = '';
  bool _isBusy = false;
  String? _keyError;
  String? _pinError;
  String? _pinWarning;
  int _shakeVersion = 0;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _verifyRecoveryKey() async {
    if (_isBusy) return;
    final raw = _keyController.text.trim();
    if (raw.isEmpty) {
      setState(() => _keyError = 'Masukkan kode pemulihan terlebih dahulu.');
      return;
    }

    setState(() {
      _isBusy = true;
      _keyError = null;
    });

    final useCase = ref.read(resetOwnerPinUseCaseProvider);
    final result = await useCase.verifyKey(raw);

    if (!mounted) return;
    setState(() => _isBusy = false);

    result.fold(
      onSuccess: (_) {
        setState(() {
          _verifiedRecoveryKey = raw;
          _step = _RecoveryStep.newPin;
          _newPin = '';
          _confirmPin = '';
          _pinError = null;
          _pinWarning = null;
        });
      },
      onError: (failure) {
        setState(() => _keyError = failure.message);
      },
    );
  }

  void _onPinDigit(String digit) {
    if (_isBusy) return;
    final current = _step == _RecoveryStep.newPin ? _newPin : _confirmPin;
    if (current.length >= 6) return;

    final next = '$current$digit';
    setState(() {
      _pinError = null;
      if (_step == _RecoveryStep.newPin) {
        _newPin = next;
      } else {
        _confirmPin = next;
      }
    });

    if (next.length == 6) {
      if (_step == _RecoveryStep.newPin) {
        final isWeak = ref.read(pinCryptoServiceProvider).isWeakPin(next);
        setState(() {
          _step = _RecoveryStep.confirmNewPin;
          _confirmPin = '';
          _pinWarning = isWeak
              ? 'PIN ini mudah ditebak. Anda tetap bisa lanjut, pastikan hanya Anda yang tahu.'
              : null;
        });
      } else {
        _submitNewPin();
      }
    }
  }

  void _onPinBackspace() {
    if (_isBusy) return;
    setState(() {
      _pinError = null;
      if (_step == _RecoveryStep.newPin && _newPin.isNotEmpty) {
        _newPin = _newPin.substring(0, _newPin.length - 1);
      } else if (_step == _RecoveryStep.confirmNewPin &&
          _confirmPin.isNotEmpty) {
        _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
      }
    });
  }

  void _onPinClear() {
    if (_isBusy) return;
    setState(() {
      _pinError = null;
      if (_step == _RecoveryStep.newPin) {
        _newPin = '';
      } else {
        _confirmPin = '';
      }
    });
  }

  Future<void> _submitNewPin() async {
    setState(() => _isBusy = true);
    final useCase = ref.read(resetOwnerPinUseCaseProvider);
    final result = await useCase.resetWithNewPin(
      recoveryKey: _verifiedRecoveryKey,
      newPin: _newPin,
      confirmPin: _confirmPin,
    );

    if (!mounted) return;
    setState(() => _isBusy = false);

    result.fold(
      onSuccess: (outcome) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => RecoveryKeyPage.rotatedKey(
              rotatedRecoveryKey: outcome.newRecoveryKey,
              rotatedSession: outcome.session,
            ),
          ),
        );
      },
      onError: (failure) {
        setState(() {
          _confirmPin = '';
          _pinError = failure.message;
          _shakeVersion++;
        });
        RToast.show(
          context,
          message: failure.message,
          tone: RToastTone.warning,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pemulihan PIN'),
        leading: BackButton(
          onPressed: () {
            if (_step == _RecoveryStep.confirmNewPin) {
              setState(() {
                _step = _RecoveryStep.newPin;
                _newPin = '';
                _confirmPin = '';
                _pinError = null;
                _pinWarning = null;
              });
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: _step == _RecoveryStep.verifyKey
            ? _VerifyRecoveryKeyView(
                controller: _keyController,
                errorText: _keyError,
                isBusy: _isBusy,
                onChanged: () {
                  if (_keyError != null) {
                    setState(() => _keyError = null);
                  }
                },
                onVerify: _verifyRecoveryKey,
              )
            : _NewPinResetView(
                isConfirmStep: _step == _RecoveryStep.confirmNewPin,
                pin: _step == _RecoveryStep.newPin ? _newPin : _confirmPin,
                errorMessage: _pinError,
                warningMessage: _pinWarning,
                shakeVersion: _shakeVersion,
                isBusy: _isBusy,
                onDigit: _onPinDigit,
                onBackspace: _onPinBackspace,
                onClear: _onPinClear,
              ),
      ),
    );
  }
}

class _VerifyRecoveryKeyView extends StatelessWidget {
  const _VerifyRecoveryKeyView({
    required this.controller,
    required this.errorText,
    required this.isBusy,
    required this.onChanged,
    required this.onVerify,
  });

  final TextEditingController controller;
  final String? errorText;
  final bool isBusy;
  final VoidCallback onChanged;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                    const AuthHeaderSection(
                      icon: LucideIcons.keyRound,
                      badge: RBadge(
                        label: 'Verifikasi Offline',
                        tone: RBadgeTone.warning,
                      ),
                      title: 'Masukkan Kode Pemulihan',
                      subtitle: 'Masukkan kode pemulihan lokal yang Anda catat saat setup toko untuk membuat PIN baru.',
                    ),
                    const SizedBox(height: 24),
                    RepaintBoundary(
                      child: RCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            RTextField(
                              key: const ValueKey('recovery_key_input'),
                              controller: controller,
                              label: 'Kode Pemulihan Lokal',
                              isRequired: true,
                              hint: 'Contoh: RDN-4K9P-7M2X',
                              helperText: 'Tidak membedakan huruf besar/kecil. Tanda strip boleh diketik atau dilewati.',
                              prefixIcon: const Icon(LucideIcons.keyRound),
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.done,
                              size: RTextFieldSize.large,
                              onChanged: (_) => onChanged(),
                              onFieldSubmitted: (_) => onVerify(),
                            ),
                            if (errorText != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                errorText!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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
                key: const ValueKey('verify_recovery_key_button'),
                label: 'Verifikasi Kode',
                size: RButtonSize.large,
                borderRadius: 16,
                isLoading: isBusy,
                leading: const Icon(LucideIcons.shieldCheck, size: 18),
                onPressed: onVerify,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NewPinResetView extends StatelessWidget {
  const _NewPinResetView({
    required this.isConfirmStep,
    required this.pin,
    required this.errorMessage,
    required this.warningMessage,
    required this.shakeVersion,
    required this.isBusy,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
  });

  final bool isConfirmStep;
  final String pin;
  final String? errorMessage;
  final String? warningMessage;
  final int shakeVersion;
  final bool isBusy;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeight = constraints.maxHeight < 640;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            PosTokens.screenPadding * 1.25,
            8,
            PosTokens.screenPadding * 1.25,
            PosTokens.screenPadding * 1.25,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  constraints.maxHeight - (PosTokens.screenPadding * 1.25 + 8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AuthHeaderSection(
                  centered: true,
                  icon: LucideIcons.rotateCcw,
                  badge: RBadge(
                    label: isConfirmStep
                        ? 'Langkah 2 dari 2'
                        : 'Langkah 1 dari 2',
                    tone: RBadgeTone.primary,
                  ),
                  title: isConfirmStep
                      ? 'Konfirmasi PIN Baru'
                      : 'Buat PIN Baru (6 Digit)',
                  subtitle: isConfirmStep
                      ? 'Masukkan ulang 6 digit PIN baru untuk menyimpan perubahan.'
                      : 'Setelah PIN baru dibuat, kode pemulihan lama akan diganti otomatis.',
                ),
                const SizedBox(height: 16),
                PinEntrySection(
                  pin: pin,
                  onDigit: onDigit,
                  onBackspace: onBackspace,
                  onClear: onClear,
                  errorMessage: errorMessage,
                  warningMessage: warningMessage,
                  shakeVersion: shakeVersion,
                  enabled: !isBusy,
                  numpadKeyHeight: isCompactHeight ? 48.0 : 56.0,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
