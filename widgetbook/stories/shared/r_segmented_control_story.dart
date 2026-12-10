import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_segmented_control.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rSegmentedControlComponent = WidgetbookComponent(
  name: 'RSegmentedControl',
  useCases: [
    WidgetbookUseCase(
      name: 'Dine-in / Takeaway & Report Range',
      builder: (context) => const StoryCenteredPadding(child: _SegmentDemo()),
    ),
  ],
);

class _SegmentDemo extends StatefulWidget {
  const _SegmentDemo();

  @override
  State<_SegmentDemo> createState() => _SegmentDemoState();
}

class _SegmentDemoState extends State<_SegmentDemo> {
  String _orderMode = 'dine_in';
  String _period = 'day';

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RSegmentedControl<String>(
          selected: _orderMode,
          segments: const [
            RSegment(
              value: 'dine_in',
              label: 'Dine-in',
              icon: LucideIcons.utensils,
            ),
            RSegment(
              value: 'takeaway',
              label: 'Takeaway',
              icon: LucideIcons.shoppingBag,
            ),
          ],
          onChanged: (val) => setState(() => _orderMode = val),
        ),
        const SizedBox(height: 20),
        RSegmentedControl<String>(
          selected: _period,
          segments: const [
            RSegment(value: 'day', label: 'Hari Ini'),
            RSegment(value: 'week', label: 'Minggu'),
            RSegment(value: 'month', label: 'Bulan'),
          ],
          onChanged: (val) => setState(() => _period = val),
        ),
      ],
    );
  }
}
