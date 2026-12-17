import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/features/catalog/presentation/providers/cashier_cart_mock_provider.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_quantity_stepper.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

/// Interactive mock cart inspection sheet opened from [RStickyCartBar] so
/// cashiers can review items, adjust quantities, or clear the cart before
/// the full Checkout module is built.
class CartPreviewSheet extends ConsumerWidget {
  const CartPreviewSheet({
    required this.onSaveBill,
    required this.onProceedCheckout,
    super.key,
  });

  final VoidCallback onSaveBill;
  final VoidCallback onProceedCheckout;

  static Future<void> show({
    required BuildContext context,
    required VoidCallback onSaveBill,
    required VoidCallback onProceedCheckout,
  }) {
    return RBottomSheet.show<void>(
      context: context,
      builder: (_) => CartPreviewSheet(
        onSaveBill: onSaveBill,
        onProceedCheckout: onProceedCheckout,
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context);
    final confirmed = await RConfirmDialog.show(
      context,
      title: 'Kosongkan keranjang?',
      message: 'Semua item yang sudah dipilih di keranjang bakal dihapus ya.',
      confirmLabel: 'Kosongkan',
      tone: RConfirmDialogTone.danger,
    );
    if (confirmed && context.mounted) {
      ref.read(cashierCartMockProvider.notifier).clear();
      navigator.pop();
      if (navigator.mounted) {
        RToast.show(
          navigator.context,
          message: 'Sip, keranjang sudah dikosongkan.',
          tone: RToastTone.info,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cashierCartMockProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return RBottomSheet(
      title: 'Keranjang Pesanan',
      subtitle: '${cart.totalItemCount} item siap dicek',
      headerTrailing: cart.lines.isNotEmpty
          ? TextButton(
              key: const ValueKey('cart_preview_clear_button'),
              onPressed: () => _confirmClear(context, ref),
              child: Text(
                'Kosongkan',
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
      footer: cart.lines.isEmpty
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Subtotal',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    RMoneyText(
                      cart.subtotalAmount,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RButton(
                        label: 'Simpan Bill',
                        variant: RButtonVariant.outlined,
                        onPressed: () {
                          Navigator.of(context).pop();
                          onSaveBill();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: RButton(
                        label: 'Bayar',
                        onPressed: () {
                          Navigator.of(context).pop();
                          onProceedCheckout();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
      child: cart.lines.isEmpty
          ? const REmptyState(
              icon: LucideIcons.shoppingBag,
              title: 'Keranjang Masih Kosong',
              description:
                  'Tap menu di layar kasir buat mulai tambah pesanan ya.',
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < cart.lines.length; i++) ...[
                  _CartPreviewLineCard(line: cart.lines[i]),
                  if (i < cart.lines.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _CartPreviewLineCard extends ConsumerWidget {
  const _CartPreviewLineCard({required this.line});

  final CartLineItem line;

  String? get _detailsText {
    final parts = <String>[];
    if (line.bundleComponents.isNotEmpty) {
      parts.add(
        'Isi: ${line.bundleComponents.map((c) => c.displayLabel).join(', ')}',
      );
    }
    if (line.variantName != null) {
      parts.add(line.variantName!);
    }
    if (line.modifiers.isNotEmpty) {
      parts.add(line.modifiers.map((m) => m.optionName).join(', '));
    }
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final details = _detailsText;

    return RCard(
      variant: RCardVariant.tonal,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.menuName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (details != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (line.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${line.note}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                RMoneyText(
                  line.lineTotal,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          RQuantityStepper(
            quantity: line.quantity,
            min: 0,
            showTrashAtMin: true,
            onChanged: (next) => ref
                .read(cashierCartMockProvider.notifier)
                .updateQuantity(line.lineKey, next),
          ),
        ],
      ),
    );
  }
}
