import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';

/// Semantic tones for [RConfirmDialog].
enum RConfirmDialogTone { primary, warning, danger }

/// Left-aligned modal confirmation dialog with structured body/footer
/// separation for high-stakes POS actions (void, shift close, clear cart).
class RConfirmDialog extends StatelessWidget {
  const RConfirmDialog({
    required this.title,
    this.eyebrow,
    this.message,
    this.content,
    this.confirmLabel = 'Konfirmasi',
    this.cancelLabel = 'Batal',
    this.tone = RConfirmDialogTone.primary,
    this.icon,
    this.showCloseButton = true,
    this.onConfirm,
    this.onCancel,
    super.key,
  });

  final String title;
  final String? eyebrow;
  final String? message;
  final Widget? content;
  final String confirmLabel;
  final String cancelLabel;
  final RConfirmDialogTone tone;
  final IconData? icon;
  final bool showCloseButton;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  /// Presents an [RConfirmDialog] and always resolves to `true` (confirmed) or
  /// `false` (cancelled or dismissed).
  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? eyebrow,
    String? message,
    Widget? content,
    String confirmLabel = 'Konfirmasi',
    String cancelLabel = 'Batal',
    RConfirmDialogTone tone = RConfirmDialogTone.primary,
    IconData? icon,
    bool showCloseButton = true,
    bool barrierDismissible = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => RConfirmDialog(
        title: title,
        eyebrow: eyebrow,
        message: message,
        content: content,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        tone: tone,
        icon: icon,
        showCloseButton: showCloseButton,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    return result ?? false;
  }

  (Color accent, IconData defaultIcon) _resolveTone(
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return switch (tone) {
      RConfirmDialogTone.primary => (
        colorScheme.primary,
        LucideIcons.circleCheck,
      ),
      RConfirmDialogTone.warning => (
        isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber,
        LucideIcons.triangleAlert,
      ),
      RConfirmDialogTone.danger => (colorScheme.error, LucideIcons.trash2),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final (accent, defaultIcon) = _resolveTone(colorScheme, isDark);
    const radius = BorderRadius.all(Radius.circular(PosTokens.cardRadius));
    final handleCancel =
        onCancel ?? () => Navigator.of(context).maybePop(false);
    final handleConfirm =
        onConfirm ?? () => Navigator.of(context).maybePop(true);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: PosTokens.screenPadding * 1.25,
        vertical: PosTokens.screenPadding,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.44),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: AppColors.espressoCharcoal.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Material(
            color: isDark
                ? colorScheme.surfaceContainerLow
                : colorScheme.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: isDark
                  ? BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.22),
                    )
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null) ...[
                        Row(
                          children: [
                            Icon(icon ?? defaultIcon, size: 15, color: accent),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                eyebrow!.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            if (showCloseButton)
                              _DialogCloseButton(onTap: handleCancel),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            title,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Icon(
                                icon ?? defaultIcon,
                                size: 20,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                title,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            if (showCloseButton)
                              _DialogCloseButton(onTap: handleCancel),
                          ],
                        ),
                      if (message != null) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            message!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                      if (content != null) ...[
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: content!,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? colorScheme.surfaceContainer
                        : colorScheme.surfaceContainerLow.withValues(
                            alpha: 0.75,
                          ),
                    border: Border(
                      top: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: isDark ? 0.22 : 0.45,
                        ),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: RButton(
                          label: cancelLabel,
                          variant: RButtonVariant.outlined,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isDark
                                ? colorScheme.surfaceContainerLow
                                : colorScheme.surfaceContainerLowest,
                          ),
                          onPressed: handleCancel,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RButton(
                          label: confirmLabel,
                          variant: tone == RConfirmDialogTone.danger
                              ? RButtonVariant.danger
                              : RButtonVariant.primary,
                          onPressed: handleConfirm,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogCloseButton extends StatelessWidget {
  const _DialogCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(PosTokens.controlRadiusSmall),
      child: Semantics(
        button: true,
        label: 'Tutup dialog',
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            LucideIcons.x,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
