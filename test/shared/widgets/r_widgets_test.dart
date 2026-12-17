import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/core/theme/app_theme.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_empty_state.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_numpad.dart';
import 'package:redneck_pos/shared/widgets/r_password_field.dart';
import 'package:redneck_pos/shared/widgets/r_quantity_stepper.dart';
import 'package:redneck_pos/shared/widgets/r_radio.dart';
import 'package:redneck_pos/shared/widgets/r_segmented_control.dart';
import 'package:redneck_pos/shared/widgets/r_select_field.dart';
import 'package:redneck_pos/shared/widgets/r_skeleton.dart';
import 'package:redneck_pos/shared/widgets/r_sticky_cart_bar.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('RMoneyText', () {
    testWidgets('formats positive, zero, and negative IDR cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RMoneyText(125500),
              RMoneyText(0),
              RMoneyText(-15000),
              RMoneyText(5000, showPositiveSign: true),
            ],
          ),
        ),
      );

      expect(find.text('Rp 125.500'), findsOneWidget);
      expect(find.text('Rp 0'), findsOneWidget);
      expect(find.text('-Rp 15.000'), findsOneWidget);
      expect(find.text('+Rp 5.000'), findsOneWidget);
    });
  });

  group('RButton', () {
    testWidgets('triggers onPressed when enabled and blocks when loading', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RButton(label: 'Bayar', onPressed: () => taps++),
              const SizedBox(height: 8),
              RButton(
                label: 'Proses',
                isLoading: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Bayar'));
      expect(taps, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'uses deep teal tertiary accent colors in light and dark modes',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            RButton(
              label: 'Simpan Bill',
              variant: RButtonVariant.accent,
              onPressed: () {},
            ),
          ),
        );

        final lightButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(
          lightButton.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.accentTeal,
        );
        expect(
          lightButton.style?.foregroundColor?.resolve(<WidgetState>{}),
          Colors.white,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Center(
                child: RButton(
                  label: 'Simpan Bill',
                  variant: RButtonVariant.accent,
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final darkButton = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(
          darkButton.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppColors.accentTealDark,
        );
        expect(
          darkButton.style?.foregroundColor?.resolve(<WidgetState>{}),
          AppColors.espressoCharcoal,
        );
      },
    );
  });

  group('RQuantityStepper', () {
    testWidgets('increments and decrements within bounds', (tester) async {
      var qty = 1;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => RQuantityStepper(
              quantity: qty,
              showTrashAtMin: true,
              onChanged: (next) => setState(() => qty = next),
            ),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.byIcon(LucideIcons.trash2), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.plus));
      await tester.pump();
      expect(qty, 2);
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(LucideIcons.minus), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.minus));
      await tester.pump();
      expect(qty, 1);
    });
  });

  group('RStickyCartBar', () {
    testWidgets(
      'disables actions when cart is empty and fires when populated',
      (tester) async {
        var paidCount = 0;
        var savedCount = 0;

        await tester.pumpWidget(
          _wrap(
            RStickyCartBar(
              itemCount: 0,
              totalAmount: 0,
              secondaryLabel: 'Simpan',
              onSecondaryPressed: () => savedCount++,
              onPrimaryPressed: () => paidCount++,
            ),
          ),
        );

        await tester.tap(find.text('Bayar'));
        await tester.tap(find.text('Simpan'));
        expect(paidCount, 0);
        expect(savedCount, 0);

        await tester.pumpWidget(
          _wrap(
            RStickyCartBar(
              itemCount: 3,
              totalAmount: 78000,
              secondaryLabel: 'Simpan',
              onSecondaryPressed: () => savedCount++,
              onPrimaryPressed: () => paidCount++,
            ),
          ),
        );

        expect(find.text('3 item'), findsOneWidget);
        expect(find.text('Rp 78.000'), findsOneWidget);

        await tester.tap(find.text('Bayar'));
        await tester.tap(find.text('Simpan'));
        expect(paidCount, 1);
        expect(savedCount, 1);
      },
    );
  });

  group('RCard, RBadge, RChip, RTextField & RPasswordField', () {
    testWidgets('render and handle basic interaction cleanly', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => RCard(
              header: const RBadge(
                label: 'Dine-in',
                tone: RBadgeTone.info,
                showDot: true,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RChip(
                    label: 'Kopi',
                    selected: selected,
                    showCheckmark: true,
                    onSelected: (v) => setState(() => selected = v),
                  ),
                  const SizedBox(height: 8),
                  const RTextField(label: 'Catatan', hint: 'Less sugar'),
                  const SizedBox(height: 8),
                  const RPasswordField(label: 'PIN Kasir'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Dine-in'), findsOneWidget);
      await tester.tap(find.text('Kopi'));
      await tester.pump();
      expect(selected, isTrue);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.eye));
      await tester.pump();
      expect(find.byIcon(LucideIcons.eyeOff), findsOneWidget);
    });

    testWidgets('RCard defaults to shadow-only elevated base card in light', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const RCard(child: Text('Menu Item'))));

      final card = tester.widget<RCard>(find.byType(RCard));
      expect(card.variant, RCardVariant.elevated);

      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(RCard),
          matching: find.byType(Material),
        ),
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.side, BorderSide.none);
    });
  });

  group('RRadio, RCheckbox, RBottomSheet & REmptyState', () {
    testWidgets('RRadio and RCheckbox update values on tap', (tester) async {
      var selected = 'ice';
      var extraShot = false;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RRadio<String>(
                  value: 'ice',
                  groupValue: selected,
                  label: 'Ice',
                  onChanged: (v) => setState(() => selected = v!),
                ),
                RRadio<String>(
                  value: 'hot',
                  groupValue: selected,
                  label: 'Hot',
                  onChanged: (v) => setState(() => selected = v!),
                ),
                RCheckbox(
                  value: extraShot,
                  label: 'Extra Shot',
                  onChanged: (v) => setState(() => extraShot = v ?? false),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Hot'));
      await tester.pump();
      expect(selected, 'hot');

      await tester.tap(find.text('Extra Shot'));
      await tester.pump();
      expect(extraShot, isTrue);
    });

    testWidgets('RBottomSheet.show displays title and child cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => RButton(
              label: 'Open Sheet',
              onPressed: () => RBottomSheet.show<void>(
                context: context,
                builder: (_) => const RBottomSheet(
                  title: 'Pilih Varian',
                  child: Text('Varian Body'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Varian'), findsOneWidget);
      expect(find.text('Varian Body'), findsOneWidget);
    });

    testWidgets('REmptyState renders title, description, and action button', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        _wrap(
          REmptyState(
            tone: REmptyStateTone.error,
            title: 'Gagal Memuat',
            description: 'Periksa koneksi lokal.',
            actionLabel: 'Coba Lagi',
            onAction: () => retried = true,
          ),
        ),
      );

      expect(find.text('Gagal Memuat'), findsOneWidget);
      expect(find.text('Periksa koneksi lokal.'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      expect(retried, isTrue);
    });
  });

  group('RToast', () {
    testWidgets('shows, replaces previous toast, and auto-dismisses', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RButton(
                  label: 'Show First',
                  onPressed: () => RToast.success(
                    context,
                    'Transaksi pertama',
                    title: 'Sukses',
                  ),
                ),
                const SizedBox(height: 8),
                RButton(
                  label: 'Show Second',
                  onPressed: () => RToast.error(context, 'Printer terputus'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show First'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Sukses'), findsOneWidget);
      expect(find.text('Transaksi pertama'), findsOneWidget);

      await tester.tap(find.text('Show Second'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Transaksi pertama'), findsNothing);
      expect(find.text('Printer terputus'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Printer terputus'), findsNothing);
    });
  });

  group('RConfirmDialog', () {
    testWidgets('returns true on confirm and false on cancel', (tester) async {
      bool? lastResult;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => RButton(
              label: 'Trigger Dialog',
              onPressed: () async {
                lastResult = await RConfirmDialog.show(
                  context,
                  eyebrow: 'Void Transaksi',
                  title: 'Void Transaksi?',
                  message: 'Aksi tidak dapat dibatalkan.',
                  confirmLabel: 'Ya, Void',
                  tone: RConfirmDialogTone.danger,
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('VOID TRANSAKSI'), findsOneWidget);
      expect(find.text('Void Transaksi?'), findsOneWidget);

      await tester.tap(find.text('Ya, Void'));
      await tester.pumpAndSettle();
      expect(lastResult, isTrue);

      await tester.tap(find.text('Trigger Dialog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(lastResult, isFalse);
    });
  });

  group(
    'RSwitch, RSegmentedControl, RSelectField, RNumpad, RSkeleton & RListTile',
    () {
      testWidgets('RSwitch and RSegmentedControl toggle cleanly', (
        tester,
      ) async {
        var enabled = false;
        var mode = 'dine_in';

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RSwitch(
                    value: enabled,
                    label: 'Auto Print',
                    onChanged: (v) => setState(() => enabled = v),
                  ),
                  RSegmentedControl<String>(
                    selected: mode,
                    segments: const [
                      RSegment(value: 'dine_in', label: 'Dine-in'),
                      RSegment(value: 'takeaway', label: 'Takeaway'),
                    ],
                    onChanged: (v) => setState(() => mode = v),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Auto Print'));
        await tester.pump();
        expect(enabled, isTrue);

        await tester.tap(find.text('Takeaway'));
        await tester.pump();
        expect(mode, 'takeaway');
      });

      testWidgets('RSelectField opens sheet and selects option', (
        tester,
      ) async {
        String? picked = 't1';

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => RSelectField<String>(
                label: 'Meja',
                value: picked,
                options: const [
                  RSelectOption(value: 't1', label: 'Meja 1'),
                  RSelectOption(value: 't2', label: 'Meja 2'),
                ],
                onChanged: (v) => setState(() => picked = v),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(RTextField));
        await tester.pumpAndSettle();

        expect(find.text('Meja 2'), findsOneWidget);
        await tester.tap(find.text('Meja 2'));
        await tester.pumpAndSettle();

        expect(picked, 't2');
      });

      testWidgets('RNumpad emits digits and backspace', (tester) async {
        final buffer = StringBuffer();
        var backspaces = 0;

        await tester.pumpWidget(
          _wrap(
            RNumpad(onDigit: buffer.write, onBackspace: () => backspaces++),
          ),
        );

        await tester.tap(find.text('5'));
        await tester.tap(find.text('00'));
        await tester.tap(find.byIcon(LucideIcons.delete));
        expect(buffer.toString(), '500');
        expect(backspaces, 1);
      });

      testWidgets('RSkeletonCard and RListTile render cleanly', (tester) async {
        var tileTapped = false;
        await tester.pumpWidget(
          _wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const RSkeletonCard(),
                RListTile(
                  title: 'Printer Bluetooth',
                  subtitle: 'Siap cetak',
                  showChevron: true,
                  onTap: () => tileTapped = true,
                ),
              ],
            ),
          ),
        );

        expect(find.byType(RSkeleton), findsWidgets);
        await tester.tap(find.text('Printer Bluetooth'));
        expect(tileTapped, isTrue);
      });
    },
  );
}
