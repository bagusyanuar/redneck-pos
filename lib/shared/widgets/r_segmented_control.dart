import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Single segment item for [RSegmentedControl].
class RSegment<T> {
  const RSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Tactile segmented switcher for rapid POS mode selection (e.g.,
/// Dine-in / Takeaway, Open Bill / Riwayat, or report date ranges).
class RSegmentedControl<T> extends StatelessWidget {
  const RSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.animationDuration = const Duration(milliseconds: 180),
    super.key,
  }) : assert(segments.length >= 2, 'Provide at least 2 segments.');

  final List<RSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final Duration animationDuration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark
              ? colorScheme.surfaceContainerLow
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(PosTokens.controlRadiusLarge),
        ),
        child: Row(
          children: [
            for (final segment in segments)
              Expanded(
                child: _SegmentTile<T>(
                  segment: segment,
                  isSelected: segment.value == selected,
                  enabled: enabled,
                  duration: animationDuration,
                  textStyle: textTheme.labelLarge,
                  onTap: () => onChanged(segment.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTile<T> extends StatelessWidget {
  const _SegmentTile({
    required this.segment,
    required this.isSelected,
    required this.enabled,
    required this.duration,
    required this.textStyle,
    required this.onTap,
  });

  final RSegment<T> segment;
  final bool isSelected;
  final bool enabled;
  final Duration duration;
  final TextStyle? textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final fg = isSelected
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(
            minHeight: PosTokens.controlHeightSmall,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                      ? colorScheme.surfaceContainerHighest
                      : colorScheme.surfaceContainerLowest)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
            boxShadow: isSelected && !isDark
                ? [
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(alpha: 0.07),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (segment.icon != null) ...[
                Icon(
                  segment.icon,
                  size: 16,
                  color: isSelected ? colorScheme.primary : fg,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  segment.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle?.copyWith(
                    color: fg,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
