import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_checkbox.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_radio.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rBottomSheetComponent = WidgetbookComponent(
  name: 'RBottomSheet',
  useCases: [
    WidgetbookUseCase(
      name: 'F&B Variant & Modifier Sheet',
      builder: (context) => StoryCenteredPadding(
        child: Builder(
          builder: (sheetContext) => RButton(
            label: 'Buka Sheet Varian Menu',
            onPressed: () {
              RBottomSheet.show<void>(
                context: sheetContext,
                builder: (_) => const _VariantSheetDemo(),
              );
            },
          ),
        ),
      ),
    ),
  ],
);

class _VariantSheetDemo extends StatefulWidget {
  const _VariantSheetDemo();

  @override
  State<_VariantSheetDemo> createState() => _VariantSheetDemoState();
}

class _VariantSheetDemoState extends State<_VariantSheetDemo> {
  String _temp = 'Ice';
  bool _extraShot = false;
  bool _oatMilk = true;

  @override
  Widget build(BuildContext context) {
    final total = 24000 + (_extraShot ? 5000 : 0) + (_oatMilk ? 6000 : 0);

    return RBottomSheet(
      title: 'Kopi Susu Gula Aren',
      subtitle: 'Pilih suhu & tambahan topping',
      footer: RButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [const Text('Tambah ke Keranjang · '), RMoneyText(total)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RRadio<String>(
            value: 'Ice',
            groupValue: _temp,
            label: 'Ice',
            onChanged: (v) => setState(() => _temp = v!),
          ),
          RRadio<String>(
            value: 'Hot',
            groupValue: _temp,
            label: 'Hot',
            onChanged: (v) => setState(() => _temp = v!),
          ),
          const Divider(height: 20),
          RCheckbox(
            value: _extraShot,
            label: 'Extra Espresso Shot',
            trailing: const RMoneyText(5000, showPositiveSign: true),
            onChanged: (v) => setState(() => _extraShot = v ?? false),
          ),
          RCheckbox(
            value: _oatMilk,
            label: 'Ganti Oat Milk',
            trailing: const RMoneyText(6000, showPositiveSign: true),
            onChanged: (v) => setState(() => _oatMilk = v ?? false),
          ),
        ],
      ),
    );
  }
}
