import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Semantic tones for [RToast] and [RToastBanner].
enum RToastTone { neutral, success, warning, info, error }

/// Screen placement for [RToast.show].
///
/// Defaults to [RToastPosition.top] so notifications never cover the bottom
/// thumb-zone [RStickyCartBar] during fast cashier checkout.
enum RToastPosition { top, bottom }

/// Visual toast card primitive that can also be rendered directly in previews
/// and widget tests.
class RToastBanner extends StatelessWidget {
  const RToastBanner({
    required this.message,
    this.title,
    this.tone = RToastTone.neutral,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    super.key,
  });

  final String message;
  final String? title;
  final RToastTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  (Color accent, IconData defaultIcon) _resolveTone(
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return switch (tone) {
      RToastTone.neutral => (
        isDark ? colorScheme.onSurface : AppColors.espressoCharcoal,
        LucideIcons.bell,
      ),
      RToastTone.success => (
        isDark ? const Color(0xFF34D399) : AppColors.paidEmerald,
        LucideIcons.circleCheck,
      ),
      RToastTone.warning => (
        isDark ? const Color(0xFFFBBF24) : AppColors.openBillAmber,
        LucideIcons.triangleAlert,
      ),
      RToastTone.info => (
        isDark ? const Color(0xFF60A5FA) : AppColors.dineInCobalt,
        LucideIcons.info,
      ),
      RToastTone.error => (colorScheme.error, LucideIcons.circleAlert),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final (accent, defaultIcon) = _resolveTone(colorScheme, isDark);
    final radius = BorderRadius.circular(PosTokens.cardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.espressoCharcoal.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: AppColors.espressoCharcoal.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(
                    PosTokens.controlRadiusMedium,
                  ),
                ),
                child: Icon(icon ?? defaultIcon, size: 18, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: title != null
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: colorScheme.primary,
                  ),
                  child: Text(
                    actionLabel!,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
              if (onDismiss != null)
                InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                  child: Semantics(
                    button: true,
                    label: 'Tutup notifikasi',
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        LucideIcons.x,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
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

/// Imperative overlay controller for showing non-blocking POS toast
/// notifications without stacking multiple banners.
abstract final class RToast {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  /// Shows a floating toast notification, replacing any active toast so rapid
  /// cashier interactions never stack overlapping banners.
  static void show(
    BuildContext context, {
    required String message,
    String? title,
    RToastTone tone = RToastTone.neutral,
    RToastPosition position = RToastPosition.top,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    dismiss();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _AnimatedToastOverlay(
        position: position,
        onDismiss: () {
          if (_activeEntry == entry) {
            dismiss();
          }
        },
        child: RToastBanner(
          title: title,
          message: message,
          tone: tone,
          icon: icon,
          actionLabel: actionLabel,
          onAction: onAction == null
              ? null
              : () {
                  onAction();
                  dismiss();
                },
          onDismiss: dismiss,
        ),
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, dismiss);
  }

  /// Convenience helper for [RToastTone.success].
  static void success(
    BuildContext context,
    String message, {
    String? title,
    RToastPosition position = RToastPosition.top,
  }) {
    show(
      context,
      message: message,
      title: title,
      tone: RToastTone.success,
      position: position,
    );
  }

  /// Convenience helper for [RToastTone.error].
  static void error(
    BuildContext context,
    String message, {
    String? title,
    RToastPosition position = RToastPosition.top,
  }) {
    show(
      context,
      message: message,
      title: title,
      tone: RToastTone.error,
      position: position,
    );
  }

  /// Dismisses the currently visible toast if any.
  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _AnimatedToastOverlay extends StatefulWidget {
  const _AnimatedToastOverlay({
    required this.position,
    required this.onDismiss,
    required this.child,
  });

  final RToastPosition position;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<_AnimatedToastOverlay> createState() => _AnimatedToastOverlayState();
}

class _AnimatedToastOverlayState extends State<_AnimatedToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    final startY = widget.position == RToastPosition.top ? -0.35 : 0.35;
    _slide = Tween<Offset>(
      begin: Offset(0, startY),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTop = widget.position == RToastPosition.top;

    return Positioned(
      top: isTop ? 0 : null,
      bottom: isTop ? null : 0,
      left: 0,
      right: 0,
      child: SafeArea(
        minimum: const EdgeInsets.symmetric(
          horizontal: PosTokens.screenPadding,
          vertical: 12,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SlideTransition(
              position: _slide,
              child: FadeTransition(
                opacity: _opacity,
                child: Dismissible(
                  key: const ValueKey('r_toast_dismissible'),
                  direction: isTop
                      ? DismissDirection.up
                      : DismissDirection.down,
                  onDismissed: (_) => widget.onDismiss(),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
