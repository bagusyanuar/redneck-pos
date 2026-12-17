import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_bottom_sheet.dart';
import 'package:redneck_pos/shared/widgets/r_button.dart';
import 'package:redneck_pos/shared/widgets/r_text_field.dart';

/// Generated variant entry carrying optional source [dimension1] name so
/// the caller can preserve already-entered first-group prices when applying.
typedef VariantCombinationEntry = ({String name, String dimension1});

/// Interactive multi-group variant combination generator (2–4 choice groups,
/// e.g. `Regular, Large` × `Hot, Ice` × `Original, Keju`).
class VariantCombinationSheet extends StatefulWidget {
  const VariantCombinationSheet({this.initialDimension1 = '', super.key});

  final String initialDimension1;

  static Future<List<VariantCombinationEntry>?> show({
    required BuildContext context,
    String initialDimension1 = '',
  }) {
    return RBottomSheet.show<List<VariantCombinationEntry>>(
      context: context,
      builder: (_) =>
          VariantCombinationSheet(initialDimension1: initialDimension1),
    );
  }

  @override
  State<VariantCombinationSheet> createState() =>
      _VariantCombinationSheetState();
}

class _VariantCombinationSheetState extends State<VariantCombinationSheet> {
  static const int _maxGroups = 4;
  static const int _maxCombinations = 24;

  late final List<TextEditingController> _groupControllers;

  @override
  void initState() {
    super.initState();
    _groupControllers = [
      TextEditingController(text: widget.initialDimension1),
      TextEditingController(),
    ];
  }

  @override
  void dispose() {
    for (final controller in _groupControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> _parseValues(String raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in raw.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return result;
  }

  List<List<String>> _activeParsedGroups() {
    return [
      for (final controller in _groupControllers)
        if (_parseValues(controller.text).isNotEmpty)
          _parseValues(controller.text),
    ];
  }

  List<VariantCombinationEntry> _buildCombinations(
    List<List<String>> activeGroups,
  ) {
    if (activeGroups.length < 2) return const [];

    var tuples = <List<String>>[
      for (final first in activeGroups.first) [first],
    ];
    for (final group in activeGroups.skip(1)) {
      final next = <List<String>>[];
      for (final prefix in tuples) {
        for (final item in group) {
          next.add([...prefix, item]);
          if (next.length >= _maxCombinations) {
            return [
              for (final tuple in next)
                (name: tuple.join(' • '), dimension1: tuple.first),
            ];
          }
        }
      }
      tuples = next;
    }

    return [
      for (final tuple in tuples)
        (name: tuple.join(' • '), dimension1: tuple.first),
    ];
  }

  void _applyPreset(TextEditingController controller, List<String> values) {
    controller.text = values.join(', ');
    setState(() {});
  }

  void _addGroup() {
    if (_groupControllers.length >= _maxGroups) return;
    setState(() {
      _groupControllers.add(TextEditingController());
    });
  }

  void _removeGroup(int index) {
    if (_groupControllers.length <= 2 || index < 2) return;
    setState(() {
      final removed = _groupControllers.removeAt(index);
      removed.dispose();
    });
  }

  List<(String label, List<String> values)> _presetsForGroup(int index) {
    return switch (index) {
      0 => const [
        ('Regular, Large', ['Regular', 'Large']),
        ('S, M, L', ['S', 'M', 'L']),
        ('Biasa, Jumbo', ['Biasa', 'Jumbo']),
      ],
      1 => const [
        ('Hot, Ice', ['Hot', 'Ice']),
        ('Original, Pedas', ['Original', 'Pedas']),
      ],
      2 => const [
        ('Original, Coklat, Keju', ['Original', 'Coklat', 'Keju']),
      ],
      _ => const [],
    };
  }

  String _hintForGroup(int index) {
    return switch (index) {
      0 => 'Misal: Regular, Large',
      1 => 'Misal: Hot, Ice',
      2 => 'Misal: Original, Coklat, Keju',
      _ => 'Misal: Pilihan A, Pilihan B',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final activeGroups = _activeParsedGroups();
    final totalRaw = activeGroups.length < 2
        ? 0
        : activeGroups.fold<int>(1, (acc, g) => acc * g.length);
    final combos = _buildCombinations(activeGroups);

    return RBottomSheet(
      title: 'Kombinasi Varian',
      subtitle:
          'Gabungin 2–4 kelompok pilihan (misal Ukuran, Suhu, Rasa) otomatis.',
      footer: RButton(
        key: const ValueKey('combo_apply_button'),
        label: combos.isEmpty
            ? 'Isi Minimal 2 Kelompok Pilihan'
            : 'Terapkan ${combos.length} Varian',
        disabled: combos.isEmpty,
        onPressed: combos.isEmpty
            ? null
            : () => Navigator.of(context).pop(combos),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _groupControllers.length; i++) ...[
            Builder(
              builder: (context) {
                final controller = _groupControllers[i];
                final presets = _presetsForGroup(i);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: RTextField(
                            key: ValueKey('combo_dim${i + 1}_field'),
                            controller: controller,
                            label: 'Pilihan ${i + 1} (pisah koma)',
                            hint: _hintForGroup(i),
                            size: RTextFieldSize.small,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        if (i >= 2) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            key: ValueKey('combo_remove_group_$i'),
                            tooltip: 'Hapus kelompok pilihan',
                            onPressed: () => _removeGroup(i),
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (presets.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 0,
                        children: [
                          for (final preset in presets)
                            RBadge(
                              label: preset.$1,
                              tone: RBadgeTone.primary,
                              variant: RBadgeVariant.outlined,
                              size: RBadgeSize.small,
                              backgroundColor: colorScheme.surface,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              onTap: () => _applyPreset(controller, preset.$2),
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          if (_groupControllers.length < _maxGroups)
            Align(
              alignment: Alignment.centerLeft,
              child: RButton(
                key: const ValueKey('combo_add_group_button'),
                label: '+ Tambah Kelompok Pilihan',
                variant: RButtonVariant.outlined,
                size: RButtonSize.small,
                isFullWidth: false,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.45),
                  ),
                ),
                onPressed: _addGroup,
              ),
            ),
          if (combos.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              totalRaw > _maxCombinations
                  ? 'Preview (${combos.length} dari $totalRaw, maks. $_maxCombinations kombinasi)'
                  : 'Preview (${combos.length} kombinasi)',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            if (totalRaw > _maxCombinations) ...[
              const SizedBox(height: 4),
              Text(
                'Kalau pilihannya banyak banget, pertimbangin pisah sebagian ke Add-On biar kasir tetap cepat.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(
                  PosTokens.controlRadiusMedium,
                ),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final combo in combos)
                    RBadge(
                      label: combo.name,
                      tone: RBadgeTone.neutral,
                      size: RBadgeSize.small,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
