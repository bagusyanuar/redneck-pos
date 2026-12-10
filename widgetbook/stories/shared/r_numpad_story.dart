import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:redneck_pos/shared/widgets/r_numpad.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rNumpadComponent = WidgetbookComponent(
  name: 'RNumpad',
  useCases: [
    WidgetbookUseCase(
      name: 'Cash Tender Input',
      builder: (context) => const StoryCenteredPadding(child: _NumpadDemo()),
    ),
  ],
);

class _NumpadDemo extends StatefulWidget {
  const _NumpadDemo();

  @override
  State<_NumpadDemo> createState() => _NumpadDemoState();
}

class _NumpadDemoState extends State<_NumpadDemo> {
  String _raw = '50000';

  int get _amount => int.tryParse(_raw) ?? 0;

  void _append(String digits) {
    if (_raw == '0') {
      setState(() => _raw = digits == '00' ? '0' : digits);
      return;
    }
    if (_raw.length + digits.length > 9) return;
    setState(() => _raw = '$_raw$digits');
  }

  void _backspace() {
    if (_raw.length <= 1) {
      setState(() => _raw = '0');
      return;
    }
    setState(() => _raw = _raw.substring(0, _raw.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Uang Diterima', style: textTheme.bodyMedium),
              RMoneyText(_amount, style: textTheme.headlineSmall),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RNumpad(
          onDigit: _append,
          onBackspace: _backspace,
          onClear: () => setState(() => _raw = '0'),
        ),
      ],
    );
  }
}
