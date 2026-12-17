import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rButtonComponent = WidgetbookComponent(
  name: 'RButton',
  useCases: [
    WidgetbookUseCase(
      name: 'Interactive',
      builder: (context) {
        final label = context.knobs.string(
          label: 'Label',
          initialValue: 'Bayar Sekarang',
        );
        final variant = context.knobs.object.dropdown<RButtonVariant>(
          label: 'Variant',
          options: RButtonVariant.values,
          labelBuilder: (v) => v.name,
        );
        final size = context.knobs.object.dropdown<RButtonSize>(
          label: 'Size',
          options: RButtonSize.values,
          initialOption: RButtonSize.medium,
          labelBuilder: (s) => s.name,
        );
        final isLoading = context.knobs.boolean(label: 'isLoading');
        final disabled = context.knobs.boolean(label: 'disabled');
        final isFullWidth = context.knobs.boolean(
          label: 'isFullWidth',
          initialValue: true,
        );
        final showIcon = context.knobs.boolean(
          label: 'Leading icon',
          initialValue: true,
        );

        return StoryCenteredPadding(
          child: RButton(
            label: label,
            variant: variant,
            size: size,
            isLoading: isLoading,
            disabled: disabled,
            isFullWidth: isFullWidth,
            leading: showIcon
                ? const Icon(LucideIcons.receipt, size: 18)
                : null,
            onPressed: () {},
          ),
        );
      },
    ),
    WidgetbookUseCase(
      name: 'All Variants',
      builder: (context) => StoryCenteredPadding(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RButton(
              label: 'Bayar (Primary)',
              leading: const Icon(LucideIcons.creditCard, size: 18),
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            RButton(
              label: 'Simpan Open Bill (Accent)',
              variant: RButtonVariant.accent,
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            RButton(
              label: 'Cetak Struk (Outlined)',
              variant: RButtonVariant.outlined,
              leading: const Icon(LucideIcons.printer, size: 18),
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            RButton(
              label: 'Void Transaksi (Danger)',
              variant: RButtonVariant.danger,
              leading: const Icon(LucideIcons.trash2, size: 18),
              onPressed: () {},
            ),
            const SizedBox(height: 10),
            RButton(
              label: 'Batal (Text)',
              variant: RButtonVariant.text,
              onPressed: () {},
            ),
          ],
        ),
      ),
    ),
  ],
);
