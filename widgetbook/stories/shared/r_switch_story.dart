import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_switch.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rSwitchComponent = WidgetbookComponent(
  name: 'RSwitch',
  useCases: [
    WidgetbookUseCase(
      name: 'POS Settings Toggles',
      builder: (context) => const StoryCenteredPadding(child: _SwitchDemo()),
    ),
  ],
);

class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo();

  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  bool _autoPrint = true;
  bool _includeTax = false;

  @override
  Widget build(BuildContext context) {
    return RCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RSwitch(
            value: _autoPrint,
            leading: const Icon(LucideIcons.printer),
            label: 'Cetak Struk Otomatis',
            subtitle: 'Cetak ke printer Bluetooth setelah pembayaran lunas',
            onChanged: (v) => setState(() => _autoPrint = v),
          ),
          const Divider(height: 16),
          RSwitch(
            value: _includeTax,
            leading: const Icon(LucideIcons.percent),
            label: 'Pajak Restoran (PB1 10%)',
            subtitle: 'Tambahkan PB1 otomatis ke subtotal order',
            onChanged: (v) => setState(() => _includeTax = v),
          ),
        ],
      ),
    );
  }
}
