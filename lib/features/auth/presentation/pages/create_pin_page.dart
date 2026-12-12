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
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Two-step 6-digit Owner PIN creation screen with non-blocking weak-PIN
/// guidance and mismatch shake feedback.
class CreatePinPage extends ConsumerStatefulWidget {
  const CreatePinPage({
    required this.storeName,
    required this.outletName,
    required this.deviceCode,
    super.key,
  });

  final String storeName;
  final String outletName;
  final String deviceCode;

  @override
  ConsumerState<CreatePinPage> createState() => _CreatePinPageState();
}

class _CreatePinPageState extends ConsumerState<CreatePinPage> {
  String _firstPin = '';
  String _confirmPin = '';
  bool _isConfirmStep = false;
  String? _errorMessage;
  String? _warningMessage;
  int _shakeVersion = 0;

  String get _activePin => _isConfirmStep ? _confirmPin : _firstPin;

  void _onDigit(String digit) {
    if (_activePin.length >= 6) return;

    setState(() {
      _errorMessage = null;
      if (_isConfirmStep) {
        _confirmPin += digit;
      } else {
        _firstPin += digit;
      }
    });

    if (_activePin.length == 6) {
      if (!_isConfirmStep) {
        _advanceToConfirm();
      } else {
        _submitConfirmation();
      }
    }
  }

  void _onBackspace() {
    if (_activePin.isEmpty) return;
    setState(() {
      _errorMessage = null;
      if (_isConfirmStep) {
        _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
      } else {
        _firstPin = _firstPin.substring(0, _firstPin.length - 1);
      }
    });
  }

  void _onClear() {
    setState(() {
      _errorMessage = null;
      if (_isConfirmStep) {
        _confirmPin = '';
      } else {
        _firstPin = '';
      }
    });
  }

  void _advanceToConfirm() {
    final crypto = ref.read(pinCryptoServiceProvider);
    final isWeak = crypto.isWeakPin(_firstPin);

    setState(() {
      _isConfirmStep = true;
      _confirmPin = '';
      _warningMessage = isWeak
          ? 'PIN ini mudah ditebak. Anda tetap bisa lanjut, pastikan hanya Anda yang tahu.'
          : null;
    });
  }

  void _backToFirstStep() {
    setState(() {
      _isConfirmStep = false;
      _firstPin = '';
      _confirmPin = '';
      _errorMessage = null;
      _warningMessage = null;
    });
  }

  void _submitConfirmation() {
    final prepareUseCase = ref.read(prepareLocalSetupUseCaseProvider);
    final result = prepareUseCase(
      storeName: widget.storeName,
      outletName: widget.outletName,
      deviceCode: widget.deviceCode,
      pin: _firstPin,
      confirmPin: _confirmPin,
    );

    result.fold(
      onSuccess: (draft) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RecoveryKeyPage.initialSetup(draft: draft),
          ),
        );
      },
      onError: (failure) {
        setState(() {
          _confirmPin = '';
          _errorMessage = failure.message;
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
        leading: BackButton(
          onPressed: () {
            if (_isConfirmStep) {
              _backToFirstStep();
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(widget.storeName),
      ),
      body: SafeArea(
        child: LayoutBuilder(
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
                      constraints.maxHeight -
                      (PosTokens.screenPadding * 1.25 + 8),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AuthHeaderSection(
                      centered: true,
                      icon: LucideIcons.shieldCheck,
                      badge: RBadge(
                        label: _isConfirmStep
                            ? 'Langkah 2 dari 2'
                            : 'Langkah 1 dari 2',
                        tone: RBadgeTone.primary,
                      ),
                      title: _isConfirmStep
                          ? 'Konfirmasi PIN Pemilik'
                          : 'Buat PIN Pemilik (6 Digit)',
                      subtitle: _isConfirmStep
                          ? 'Masukkan ulang 6 digit PIN yang baru saja dibuat.'
                          : 'PIN ini melindungi akses kasir di perangkat Anda setiap hari.',
                    ),
                    const SizedBox(height: 16),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PinEntrySection(
                          pin: _activePin,
                          onDigit: _onDigit,
                          onBackspace: _onBackspace,
                          onClear: _onClear,
                          errorMessage: _errorMessage,
                          warningMessage: _warningMessage,
                          shakeVersion: _shakeVersion,
                          numpadKeyHeight: isCompactHeight ? 48.0 : 56.0,
                        ),
                        if (_isConfirmStep) ...[
                          const SizedBox(height: 8),
                          RButton(
                            label: 'Ubah PIN Pertama',
                            variant: RButtonVariant.text,
                            size: RButtonSize.small,
                            isFullWidth: false,
                            onPressed: _backToFirstStep,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
