import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_confirm_dialog.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rConfirmDialogComponent = WidgetbookComponent(
  name: 'RConfirmDialog',
  useCases: [
    WidgetbookUseCase(
      name: 'Interactive POS Confirmation',
      builder: (context) {
        final tone = context.knobs.object.dropdown<RConfirmDialogTone>(
          label: 'Tone',
          options: RConfirmDialogTone.values,
          initialOption: RConfirmDialogTone.danger,
          labelBuilder: (t) => t.name,
        );
        final showOrderSummary = context.knobs.boolean(
          label: 'Show Order Summary Slot',
          initialValue: true,
        );

        return StoryCenteredPadding(
          child: Builder(
            builder: (dialogContext) => RButton(
              label: 'Buka Dialog (${tone.name})',
              variant: tone == RConfirmDialogTone.danger
                  ? RButtonVariant.danger
                  : RButtonVariant.primary,
              onPressed: () {
                RConfirmDialog.show(
                  dialogContext,
                  tone: tone,
                  eyebrow: switch (tone) {
                    RConfirmDialogTone.danger => 'Void Transaksi',
                    RConfirmDialogTone.warning => 'Tutup Shift',
                    RConfirmDialogTone.primary => 'Selesaikan Tagihan',
                  },
                  title: switch (tone) {
                    RConfirmDialogTone.danger => 'Void Transaksi #014?',
                    RConfirmDialogTone.warning => 'Tutup Shift Kasir?',
                    RConfirmDialogTone.primary => 'Selesaikan Open Bill?',
                  },
                  message: switch (tone) {
                    RConfirmDialogTone.danger => 'Stok akan dikembalikan lewat ledger dan aksi ini tercatat di riwayat shift.',
                    RConfirmDialogTone.warning => 'Pastikan uang laci kasir sudah dihitung sebelum menutup shift hari ini.',
                    RConfirmDialogTone.primary =>
                      'Tagihan Meja 4 akan ditandai lunas dan siap dicetak.',
                  },
                  confirmLabel: switch (tone) {
                    RConfirmDialogTone.danger => 'Ya, Void',
                    RConfirmDialogTone.warning => 'Tutup Shift',
                    RConfirmDialogTone.primary => 'Ya, Lanjutkan',
                  },
                  content: showOrderSummary
                      ? const RCard(
                          variant: RCardVariant.tonal,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Meja 4 · 3 item'),
                              RMoneyText(78000),
                            ],
                          ),
                        )
                      : null,
                );
              },
            ),
          ),
        );
      },
    ),
    WidgetbookUseCase(
      name: 'Direct Layout Preview',
      builder: (context) => Center(
        child: RConfirmDialog(
          tone: RConfirmDialogTone.danger,
          eyebrow: 'Void Transaksi',
          title: 'Void Transaksi #014?',
          message: 'Stok akan dikembalikan lewat ledger dan aksi ini tercatat di riwayat shift.',
          confirmLabel: 'Ya, Void',
          onConfirm: () {},
          onCancel: () {},
          content: const RCard(
            variant: RCardVariant.tonal,
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text('Meja 4 · 3 item'), RMoneyText(78000)],
            ),
          ),
        ),
      ),
    ),
  ],
);
