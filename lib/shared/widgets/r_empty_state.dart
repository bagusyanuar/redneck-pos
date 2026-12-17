import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';

/// Semantic mode for [REmptyState].
enum REmptyStateTone { neutral, error }

/// Consistent empty and error state display across POS screens.
class REmptyState extends StatelessWidget {
  const REmptyState({
    required this.title,
    this.description,
    this.icon,
    this.tone = REmptyStateTone.neutral,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? description;
  final IconData? icon;
  final REmptyStateTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isError = tone == REmptyStateTone.error;

    final badgeColor = isError
        ? colorScheme.error.withValues(alpha: 0.12)
        : colorScheme.surfaceContainerLow;
    final iconColor = isError
        ? colorScheme.error
        : colorScheme.onSurfaceVariant;
    final resolvedIcon =
        icon ?? (isError ? LucideIcons.circleAlert : LucideIcons.utensils);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PosTokens.screenPadding * 1.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(PosTokens.cardRadius),
              ),
              child: Icon(resolvedIcon, size: 28, color: iconColor),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 6),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              RButton(
                label: actionLabel,
                variant: isError
                    ? RButtonVariant.primary
                    : RButtonVariant.accent,
                isFullWidth: false,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
