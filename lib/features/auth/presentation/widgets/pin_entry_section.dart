import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/features/auth/presentation/widgets/pin_dots_indicator.dart';
import 'package:redneck_pos/shared/widgets/r_numpad.dart';

/// Thumb-zone 6-digit PIN entry section combining [PinDotsIndicator], inline
/// error/warning/cooldown banners, and [RNumpad].
class PinEntrySection extends StatelessWidget {
  const PinEntrySection({
    required this.pin,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    this.errorMessage,
    this.warningMessage,
    this.cooldownSeconds = 0,
    this.shakeVersion = 0,
    this.enabled = true,
    this.numpadKeyHeight = 56.0,
    super.key,
  });

  final String pin;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final String? errorMessage;
  final String? warningMessage;
  final int cooldownSeconds;
  final int shakeVersion;
  final bool enabled;
  final double numpadKeyHeight;

  bool get _isLockedOut => cooldownSeconds > 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PinDotsIndicator(
          filledCount: pin.length,
          hasError: errorMessage != null || _isLockedOut,
          shakeVersion: shakeVersion,
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _PinStatusBanner(
            cooldownSeconds: cooldownSeconds,
            errorMessage: errorMessage,
            warningMessage: warningMessage,
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: RNumpad(
            showDoubleZero: false,
            enabled: enabled && !_isLockedOut,
            keyHeight: numpadKeyHeight,
            spacing: 10,
            onDigit: (digit) {
              HapticFeedback.lightImpact();
              onDigit(digit);
            },
            onBackspace: () {
              HapticFeedback.selectionClick();
              onBackspace();
            },
            onClear: () {
              HapticFeedback.selectionClick();
              onClear();
            },
          ),
        ),
      ],
    );
  }
}

class _PinStatusBanner extends StatelessWidget {
  const _PinStatusBanner({
    required this.cooldownSeconds,
    this.errorMessage,
    this.warningMessage,
  });

  final int cooldownSeconds;
  final String? errorMessage;
  final String? warningMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    if (cooldownSeconds > 0) {
      return _FeedbackBanner(
        key: const ValueKey('cooldown_banner'),
        icon: LucideIcons.timer,
        message:
            'Terlalu banyak percobaan. Coba lagi dalam $cooldownSeconds dtk',
        accent: colorScheme.error,
        backgroundColor: colorScheme.error.withValues(alpha: 0.10),
        textTheme: textTheme,
        tabular: true,
      );
    }

    if (errorMessage != null) {
      return _FeedbackBanner(
        key: ValueKey('error_$errorMessage'),
        icon: LucideIcons.circleAlert,
        message: errorMessage!,
        accent: colorScheme.error,
        backgroundColor: colorScheme.error.withValues(alpha: 0.10),
        textTheme: textTheme,
      );
    }

    if (warningMessage != null) {
      final amber = isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber;
      return _FeedbackBanner(
        key: ValueKey('warn_$warningMessage'),
        icon: LucideIcons.shieldAlert,
        message: warningMessage!,
        accent: amber,
        backgroundColor: amber.withValues(alpha: 0.12),
        textTheme: textTheme,
      );
    }

    return const SizedBox(key: ValueKey('empty_status'), height: 40);
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.icon,
    required this.message,
    required this.accent,
    required this.backgroundColor,
    required this.textTheme,
    this.tabular = false,
    super.key,
  });

  final IconData icon;
  final String message;
  final Color accent;
  final Color backgroundColor;
  final TextTheme textTheme;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 40, maxWidth: 360),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
                fontFeatures: tabular
                    ? const [FontFeature.tabularFigures()]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
