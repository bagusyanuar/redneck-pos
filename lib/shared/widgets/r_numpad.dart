import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Tactile numeric keypad for cash tender input, cashier PIN entry, and
/// discount amounts without waiting for the system soft keyboard.
class RNumpad extends StatelessWidget {
  const RNumpad({
    required this.onDigit,
    required this.onBackspace,
    this.onClear,
    this.showDoubleZero = true,
    this.enabled = true,
    this.keyHeight = 56.0,
    this.spacing = 8.0,
    super.key,
  });

  /// Called with `'0'..'9'` or `'00'` when [showDoubleZero] is enabled.
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onClear;
  final bool showDoubleZero;
  final bool enabled;
  final double keyHeight;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(['1', '2', '3']),
        SizedBox(height: spacing),
        _buildRow(['4', '5', '6']),
        SizedBox(height: spacing),
        _buildRow(['7', '8', '9']),
        SizedBox(height: spacing),
        Row(
          children: [
            Expanded(
              child: showDoubleZero
                  ? _NumpadKey(
                      label: '00',
                      height: keyHeight,
                      enabled: enabled,
                      onTap: () => onDigit('00'),
                    )
                  : (onClear != null
                        ? _NumpadKey(
                            label: 'C',
                            height: keyHeight,
                            enabled: enabled,
                            isTonalAction: true,
                            onTap: onClear!,
                          )
                        : SizedBox(height: keyHeight)),
            ),
            SizedBox(width: spacing),
            Expanded(
              child: _NumpadKey(
                label: '0',
                height: keyHeight,
                enabled: enabled,
                onTap: () => onDigit('0'),
              ),
            ),
            SizedBox(width: spacing),
            Expanded(
              child: _NumpadKey(
                icon: LucideIcons.delete,
                tooltip: 'Hapus satu digit',
                height: keyHeight,
                enabled: enabled,
                isTonalAction: true,
                onTap: onBackspace,
                onLongPress: onClear,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          Expanded(
            child: _NumpadKey(
              label: digits[i],
              height: keyHeight,
              enabled: enabled,
              onTap: () => onDigit(digits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _NumpadKey extends StatelessWidget {
  const _NumpadKey({
    required this.height,
    required this.enabled,
    required this.onTap,
    this.label,
    this.icon,
    this.tooltip,
    this.isTonalAction = false,
    this.onLongPress,
  });

  final String? label;
  final IconData? icon;
  final String? tooltip;
  final double height;
  final bool enabled;
  final bool isTonalAction;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(PosTokens.controlRadiusLarge);

    final bgColor = isTonalAction
        ? colorScheme.surfaceContainerLow
        : (isDark
              ? colorScheme.surfaceContainer
              : colorScheme.surfaceContainerLowest);

    final fgColor = enabled
        ? colorScheme.onSurface
        : colorScheme.onSurface.withValues(alpha: 0.35);

    final keyWidget = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: isDark || isTonalAction
            ? const []
            : [
                BoxShadow(
                  color: AppColors.espressoCharcoal.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: bgColor,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          onLongPress: enabled ? onLongPress : null,
          borderRadius: radius,
          child: SizedBox(
            height: height,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 20, color: fgColor)
                  : Text(
                      label!,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: fgColor,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: keyWidget);
    }
    return keyWidget;
  }
}
