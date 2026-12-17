import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Full-focus Cashier top navigation bar displaying the active store identity
/// on the left and quick Open Bill + Settings Hub actions on the right.
class CashierAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CashierAppBar({
    required this.storeName,
    required this.outletLabel,
    required this.onOpenBillsTap,
    required this.onSettingsTap,
    this.openBillCount = 0,
    super.key,
  });

  final String storeName;
  final String outletLabel;
  final VoidCallback onOpenBillsTap;
  final VoidCallback onSettingsTap;
  final int openBillCount;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;
    final localAccent = isDark
        ? const Color(0xFF34D399)
        : AppColors.paidEmerald;

    return Material(
      color: colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: preferredSize.height,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PosTokens.screenPadding,
              6,
              PosTokens.screenPadding * 0.75,
              6,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.utensils,
                    size: 18,
                    color: colorScheme.onSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: localAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              outletLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _OpenBillAction(count: openBillCount, onTap: onOpenBillsTap),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Menu & Pengaturan',
                  child: InkWell(
                    key: const ValueKey('cashier_settings_button'),
                    onTap: onSettingsTap,
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: PosTokens.minTouchTarget,
                        minHeight: PosTokens.minTouchTarget,
                      ),
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            LucideIcons.settings,
                            size: 20,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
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

class _OpenBillAction extends StatelessWidget {
  const _OpenBillAction({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final hasBills = count > 0;

    return Tooltip(
      message: 'Open Bill',
      child: InkWell(
        key: const ValueKey('cashier_open_bills_button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(PosTokens.pillRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: PosTokens.minTouchTarget,
            minHeight: PosTokens.minTouchTarget,
          ),
          child: Center(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: hasBills
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(PosTokens.pillRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.receiptText,
                    size: 16,
                    color: hasBills
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    hasBills ? 'Bill ($count)' : 'Bill',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hasBills
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
