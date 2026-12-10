import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Mobile-first quantity stepper (`-  qty  +`) with minimum `48x48` dp touch
/// targets and tabular digits for fast POS cart adjustments.
class RQuantityStepper extends StatelessWidget {
  const RQuantityStepper({
    required this.quantity,
    required this.onChanged,
    this.min = 0,
    this.max,
    this.enabled = true,
    this.showTrashAtMin = false,
    super.key,
  }) : assert(quantity >= 0, 'quantity must be non-negative'),
       assert(min >= 0, 'min must be non-negative');

  final int quantity;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final bool enabled;

  /// When `true` and [quantity] <= 1 (with [min] == 0), shows a trash icon
  /// instead of minus to signal item removal.
  final bool showTrashAtMin;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final canDecrement = enabled && quantity > min;
    final canIncrement = enabled && (max == null || quantity < max!);
    final isRemoveAction = showTrashAtMin && quantity == 1 && min == 0;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: isRemoveAction ? LucideIcons.trash2 : LucideIcons.minus,
            tooltip: isRemoveAction ? 'Hapus item' : 'Kurangi jumlah',
            onTap: canDecrement ? () => onChanged(quantity - 1) : null,
            iconColor: isRemoveAction
                ? colorScheme.error
                : colorScheme.onSurface,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32),
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: enabled
                    ? colorScheme.onSurface
                    : colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
          _StepperButton(
            icon: LucideIcons.plus,
            tooltip: 'Tambah jumlah',
            onTap: canIncrement ? () => onChanged(quantity + 1) : null,
            iconColor: colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    final resolvedColor = isEnabled
        ? iconColor
        : Theme.of(context).colorScheme.onSurfaceVariant
              .withValues(alpha: 0.35);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PosTokens.controlRadiusMedium),
        child: SizedBox(
          width: PosTokens.minTouchTarget,
          height: PosTokens.minTouchTarget,
          child: Center(child: Icon(icon, size: 18, color: resolvedColor)),
        ),
      ),
    );
  }
}
