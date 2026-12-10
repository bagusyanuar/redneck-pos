import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Standard mobile-first modal bottom sheet container for POS flows such as
/// menu variant/modifier selection, open-bill details, and quick checkout.
class RBottomSheet extends StatelessWidget {
  const RBottomSheet({
    required this.child,
    this.title,
    this.subtitle,
    this.headerTrailing,
    this.footer,
    this.showDragHandle = true,
    this.showCloseButton = true,
    this.contentPadding,
    super.key,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? headerTrailing;
  final Widget? footer;
  final bool showDragHandle;
  final bool showCloseButton;
  final EdgeInsetsGeometry? contentPadding;

  /// Presents an [RBottomSheet] cleanly with rounded top corners and keyboard
  /// inset awareness.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = true,
    bool useSafeArea = true,
    bool isDismissible = true,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      isDismissible: isDismissible,
      backgroundColor: isDark
          ? theme.colorScheme.surfaceContainerLow
          : theme.colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(PosTokens.sheetRadius),
        ),
      ),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showDragHandle)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(PosTokens.pillRadius),
                    ),
                  ),
                ),
              ),
            if (title != null || showCloseButton || headerTrailing != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PosTokens.screenPadding,
                  12,
                  8,
                  8,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (title != null)
                            Text(
                              title!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ?headerTrailing,
                    if (showCloseButton)
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(LucideIcons.x, size: 20),
                      ),
                  ],
                ),
              ),
            Flexible(
              child: SingleChildScrollView(
                padding:
                    contentPadding ??
                    const EdgeInsets.fromLTRB(
                      PosTokens.screenPadding,
                      8,
                      PosTokens.screenPadding,
                      PosTokens.screenPadding,
                    ),
                child: child,
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PosTokens.screenPadding,
                  8,
                  PosTokens.screenPadding,
                  PosTokens.screenPadding,
                ),
                child: footer!,
              ),
          ],
        ),
      ),
    );
  }
}
