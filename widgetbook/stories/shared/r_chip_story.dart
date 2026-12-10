import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_chip.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rChipComponent = WidgetbookComponent(
  name: 'RChip',
  useCases: [
    WidgetbookUseCase(
      name: 'Menu Category Filters',
      builder: (context) => const StoryCenteredPadding(child: _CategoryRow()),
    ),
  ],
);

class _CategoryRow extends StatefulWidget {
  const _CategoryRow();

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  String _selected = 'Semua';

  static const _categories = <(String, int)>[
    ('Semua', 24),
    ('Kopi & Minuman', 10),
    ('Makanan Berat', 8),
    ('Snack', 6),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (name, count) in _categories)
          RChip(
            label: name,
            count: count,
            selected: _selected == name,
            showCheckmark: true,
            onSelected: (_) => setState(() => _selected = name),
          ),
      ],
    );
  }
}
