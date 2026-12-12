import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Size presets for [RSwitch].
enum RSwitchSize { small, medium }

/// Animated toggle switch for POS settings, menu availability, and taxes.
class RSwitch extends StatelessWidget {
  const RSwitch({
    required this.value,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.leading,
    this.activeColor,
    this.size = RSwitchSize.medium,
    this.animationDuration = const Duration(milliseconds: 180),
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? subtitle;
  final Widget? leading;
  final Color? activeColor;
  final RSwitchSize size;
  final Duration animationDuration;

  bool get _isEnabled => onChanged != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    final resolvedActive = activeColor ?? colorScheme.primary;
    final trackColor = value
        ? (_isEnabled ? resolvedActive : resolvedActive.withValues(alpha: 0.4))
        : (isDark
              ? colorScheme.surfaceContainerHighest
              : colorScheme.surfaceContainer);

    final (trackWidth, trackHeight, knobSize, trackPadding) = switch (size) {
      RSwitchSize.small => (38.0, 22.0, 16.0, 3.0),
      RSwitchSize.medium => (48.0, 28.0, 22.0, 3.0),
    };

    final thumb = AnimatedContainer(
      duration: animationDuration,
      curve: Curves.easeOutCubic,
      width: trackWidth,
      height: trackHeight,
      padding: EdgeInsets.all(trackPadding),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(PosTokens.pillRadius),
      ),
      child: AnimatedAlign(
        duration: animationDuration,
        curve: Curves.easeOutCubic,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: knobSize,
          height: knobSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: value
                ? colorScheme.onPrimary
                : (isDark
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.surfaceContainerLowest),
            boxShadow: [
              BoxShadow(
                color: AppColors.espressoCharcoal.withValues(alpha: 0.14),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );

    if (label == null && subtitle == null && leading == null) {
      return Semantics(
        toggled: value,
        enabled: _isEnabled,
        child: InkWell(
          onTap: _isEnabled ? () => onChanged!(!value) : null,
          borderRadius: BorderRadius.circular(PosTokens.pillRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: PosTokens.minTouchTarget,
              minHeight: PosTokens.minTouchTarget,
            ),
            child: Center(child: thumb),
          ),
        ),
      );
    }

    return Semantics(
      toggled: value,
      enabled: _isEnabled,
      child: InkWell(
        onTap: _isEnabled ? () => onChanged!(!value) : null,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PosTokens.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                if (leading != null) ...[
                  IconTheme.merge(
                    data: IconThemeData(
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    child: leading!,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (label != null)
                        Text(
                          label!,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: _isEnabled
                                ? colorScheme.onSurface
                                : colorScheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                thumb,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
