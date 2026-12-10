import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_toast.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rToastComponent = WidgetbookComponent(
  name: 'RToast',
  useCases: [
    WidgetbookUseCase(
      name: 'Interactive Overlay',
      builder: (context) {
        final tone = context.knobs.object.dropdown<RToastTone>(
          label: 'Tone',
          options: RToastTone.values,
          initialOption: RToastTone.success,
          labelBuilder: (t) => t.name,
        );
        final position = context.knobs.object.dropdown<RToastPosition>(
          label: 'Position',
          options: RToastPosition.values,
          initialOption: RToastPosition.top,
          labelBuilder: (p) => p.name,
        );
        final showAction = context.knobs.boolean(
          label: 'Show Action (Undo/Cetak)',
        );

        return StoryCenteredPadding(
          child: Builder(
            builder: (toastContext) => RButton(
              label: 'Tampilkan Toast (${tone.name})',
              onPressed: () {
                RToast.show(
                  toastContext,
                  tone: tone,
                  position: position,
                  title: switch (tone) {
                    RToastTone.success => 'Pembayaran Berhasil',
                    RToastTone.warning => 'Mode Offline Aktif',
                    RToastTone.info => 'Open Bill Disimpan',
                    RToastTone.error => 'Printer Belum Terhubung',
                    RToastTone.neutral => 'Info Kasir',
                  },
                  message: switch (tone) {
                    RToastTone.success => 'Struk #K1-261210-014 tercatat.',
                    RToastTone.warning =>
                      'Order tetap diproses lokal dan sync otomatis nanti.',
                    RToastTone.info => 'Meja 4 · 3 item masuk antrean.',
                    RToastTone.error =>
                      'Nyalakan Bluetooth printer lalu coba cetak ulang.',
                    RToastTone.neutral => 'Shift kasir pagi dimulai.',
                  },
                  actionLabel: showAction ? 'Cetak' : null,
                  onAction: showAction ? () {} : null,
                );
              },
            ),
          ),
        );
      },
    ),
    WidgetbookUseCase(
      name: 'All Tones (Banner Preview)',
      builder: (context) => StoryCenteredPadding(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RToastBanner(
              tone: RToastTone.success,
              title: 'Pembayaran Lunas',
              message: 'Rp 78.000 diterima via QRIS.',
            ),
            const SizedBox(height: 12),
            RToastBanner(
              tone: RToastTone.info,
              title: 'Open Bill Disimpan',
              message: 'Meja 4 · 2 item ditambahkan.',
              actionLabel: 'Lihat',
              onAction: () {},
            ),
            const SizedBox(height: 12),
            const RToastBanner(
              tone: RToastTone.warning,
              title: 'Mode Offline',
              message: 'Transaksi aman tersimpan di perangkat.',
            ),
            const SizedBox(height: 12),
            RToastBanner(
              tone: RToastTone.error,
              title: 'Gagal Cetak Struk',
              message: 'Printer thermal 58mm tidak merespons.',
              onDismiss: () {},
            ),
          ],
        ),
      ),
    ),
  ],
);
