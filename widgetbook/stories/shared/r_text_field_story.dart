import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rTextFieldComponent = WidgetbookComponent(
  name: 'RTextField',
  useCases: [
    WidgetbookUseCase(
      name: 'Interactive',
      builder: (context) {
        final label = context.knobs.string(
          label: 'Label',
          initialValue: 'Cari Menu',
        );
        final hint = context.knobs.string(
          label: 'Hint',
          initialValue: 'Ketik nama kopi atau makanan...',
        );
        final variant = context.knobs.object.dropdown<RTextFieldVariant>(
          label: 'Variant',
          options: RTextFieldVariant.values,
          labelBuilder: (v) => v.name,
        );
        final size = context.knobs.object.dropdown<RTextFieldSize>(
          label: 'Size',
          options: RTextFieldSize.values,
          initialOption: RTextFieldSize.medium,
          labelBuilder: (s) => s.name,
        );
        final isRequired = context.knobs.boolean(label: 'isRequired');

        return StoryCenteredPadding(
          child: RTextField(
            label: label,
            hint: hint,
            variant: variant,
            size: size,
            isRequired: isRequired,
            prefixIcon: const Icon(LucideIcons.search),
          ),
        );
      },
    ),
  ],
);
