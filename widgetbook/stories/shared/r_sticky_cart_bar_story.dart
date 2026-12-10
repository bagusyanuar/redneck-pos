import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_sticky_cart_bar.dart';
import 'package:widgetbook/widgetbook.dart';

final WidgetbookComponent rStickyCartBarComponent = WidgetbookComponent(
  name: 'RStickyCartBar',
  useCases: [
    WidgetbookUseCase(
      name: 'Mobile Checkout Bar',
      builder: (context) {
        final itemCount = context.knobs.int.slider(
          label: 'Item Count',
          initialValue: 3,
          min: 0,
          max: 20,
        );
        final totalAmount = context.knobs.int.input(
          label: 'Total (IDR)',
          initialValue: 78000,
        );
        final showSaveBill = context.knobs.boolean(
          label: 'Show Simpan Bill',
          initialValue: true,
        );
        final isLoading = context.knobs.boolean(label: 'isLoading');

        return Align(
          alignment: Alignment.bottomCenter,
          child: RStickyCartBar(
            itemCount: itemCount,
            totalAmount: totalAmount,
            secondaryLabel: showSaveBill ? 'Simpan' : null,
            onSecondaryPressed: showSaveBill ? () {} : null,
            isLoading: isLoading,
            onSummaryTap: () {},
            onPrimaryPressed: () {},
          ),
        );
      },
    ),
  ],
);
