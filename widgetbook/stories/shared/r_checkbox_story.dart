import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rCheckboxComponent = WidgetbookComponent(
  name: 'RCheckbox',
  useCases: [
    WidgetbookUseCase(
      name: 'Menu Modifiers',
      builder: (context) => const StoryCenteredPadding(child: _CheckboxDemo()),
    ),
  ],
);

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo();

  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool _lessSugar = true;
  bool _extraCheese = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RCheckbox(
          value: _lessSugar,
          label: 'Less Sugar',
          subtitle: 'Tanpa tambahan biaya',
          onChanged: (v) => setState(() => _lessSugar = v ?? false),
        ),
        RCheckbox(
          value: _extraCheese,
          label: 'Extra Keju Cheddar',
          trailing: const RMoneyText(4000, showPositiveSign: true),
          onChanged: (v) => setState(() => _extraCheese = v ?? false),
        ),
      ],
    );
  }
}
