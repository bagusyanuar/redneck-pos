import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/core/theme/app_colors.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rMoneyTextComponent = WidgetbookComponent(
  name: 'RMoneyText',
  useCases: [
    WidgetbookUseCase(
      name: 'Tabular Currency Showcase',
      builder: (context) {
        final amount = context.knobs.int.input(
          label: 'Amount (IDR)',
          initialValue: 125500,
        );
        final textTheme = Theme.of(context).textTheme;

        return StoryCenteredPadding(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RMoneyText(amount, style: textTheme.headlineMedium),
              const SizedBox(height: 8),
              const RMoneyText(-15000, color: AppColors.voidCrimson),
              const SizedBox(height: 8),
              const RMoneyText(
                24500,
                showPositiveSign: true,
                color: AppColors.paidEmerald,
              ),
            ],
          ),
        );
      },
    ),
  ],
);
