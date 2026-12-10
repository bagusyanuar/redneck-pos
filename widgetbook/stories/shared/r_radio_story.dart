import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_radio.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rRadioComponent = WidgetbookComponent(
  name: 'RRadio',
  useCases: [
    WidgetbookUseCase(
      name: 'Order Type Selection',
      builder: (context) => const StoryCenteredPadding(child: _RadioDemo()),
    ),
  ],
);

class _RadioDemo extends StatefulWidget {
  const _RadioDemo();

  @override
  State<_RadioDemo> createState() => _RadioDemoState();
}

class _RadioDemoState extends State<_RadioDemo> {
  String _orderType = 'dine_in';

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RRadio<String>(
          value: 'dine_in',
          groupValue: _orderType,
          label: 'Dine-in',
          subtitle: 'Makan di tempat (bisa pilih meja / open bill)',
          onChanged: (v) => setState(() => _orderType = v!),
        ),
        RRadio<String>(
          value: 'takeaway',
          groupValue: _orderType,
          label: 'Takeaway',
          subtitle: 'Bungkus bawa pulang',
          onChanged: (v) => setState(() => _orderType = v!),
        ),
      ],
    );
  }
}
