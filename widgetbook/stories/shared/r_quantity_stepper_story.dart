import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_quantity_stepper.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rQuantityStepperComponent = WidgetbookComponent(
  name: 'RQuantityStepper',
  useCases: [
    WidgetbookUseCase(
      name: 'Interactive',
      builder: (context) => const StoryCenteredPadding(child: _StepperDemo()),
    ),
  ],
);

class _StepperDemo extends StatefulWidget {
  const _StepperDemo();

  @override
  State<_StepperDemo> createState() => _StepperDemoState();
}

class _StepperDemoState extends State<_StepperDemo> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    return RQuantityStepper(
      quantity: _qty,
      showTrashAtMin: true,
      onChanged: (next) => setState(() => _qty = next),
    );
  }
}
