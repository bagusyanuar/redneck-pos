import 'package:redneck_pos/shared/widgets/r_password_field.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rPasswordFieldComponent = WidgetbookComponent(
  name: 'RPasswordField',
  useCases: [
    WidgetbookUseCase(
      name: 'Default',
      builder: (context) {
        final label = context.knobs.string(
          label: 'Label',
          initialValue: 'PIN Kasir',
        );
        return StoryCenteredPadding(
          child: RPasswordField(
            label: label,
            hint: 'Masukkan PIN 6 digit',
            isRequired: true,
          ),
        );
      },
    ),
  ],
);
