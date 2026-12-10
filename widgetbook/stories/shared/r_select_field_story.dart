import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_select_field.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rSelectFieldComponent = WidgetbookComponent(
  name: 'RSelectField',
  useCases: [
    WidgetbookUseCase(
      name: 'POS Table & Payment Picker',
      builder: (context) => const StoryCenteredPadding(child: _SelectDemo()),
    ),
  ],
);

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();

  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? _table = 't4';

  static const _tables = [
    RSelectOption(
      value: 't1',
      label: 'Meja 1',
      subtitle: 'Area Indoor · 2 Kursi',
    ),
    RSelectOption(
      value: 't2',
      label: 'Meja 2',
      subtitle: 'Area Indoor · 4 Kursi',
    ),
    RSelectOption(
      value: 't4',
      label: 'Meja 4',
      subtitle: 'Area Outdoor · 4 Kursi',
    ),
    RSelectOption(value: 'bar', label: 'Bar Counter', subtitle: 'Single Seat'),
  ];

  @override
  Widget build(BuildContext context) {
    return RSelectField<String>(
      label: 'Nomor Meja',
      hint: 'Pilih meja dine-in',
      sheetTitle: 'Pilih Meja Tersedia',
      searchable: true,
      searchHint: 'Cari nomor meja atau area...',
      prefixIcon: const Icon(LucideIcons.armchair),
      value: _table,
      options: _tables,
      onChanged: (val) => setState(() => _table = val),
    );
  }
}
