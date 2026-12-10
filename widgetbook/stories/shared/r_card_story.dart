import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rCardComponent = WidgetbookComponent(
  name: 'RCard',
  useCases: [
    WidgetbookUseCase(
      name: 'POS Menu & Order Card',
      builder: (context) {
        final variant = context.knobs.object.dropdown<RCardVariant>(
          label: 'Variant',
          options: RCardVariant.values,
          initialOption: RCardVariant.elevated,
          labelBuilder: (v) => v.name,
        );

        return StoryCenteredPadding(
          child: RCard(
            variant: variant,
            onTap: () {},
            header: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RBadge(label: 'Dine-in · Meja 4', tone: RBadgeTone.info),
                RBadge(
                  label: 'Open Bill',
                  tone: RBadgeTone.warning,
                  showDot: true,
                ),
              ],
            ),
            footer: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.clock, size: 14),
                    SizedBox(width: 4),
                    Text('14:20 WIB'),
                  ],
                ),
                RMoneyText(78000),
              ],
            ),
            child: const Text('2x Kopi Susu Gula Aren, 1x Nasi Goreng Spesial'),
          ),
        );
      },
    ),
    WidgetbookUseCase(
      name: 'All Variants',
      builder: (context) => StoryCenteredPadding(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RCard(
              variant: RCardVariant.elevated,
              onTap: () {},
              header: const RBadge(
                label: 'Base Card (Elevated · Shadow Only)',
                tone: RBadgeTone.primary,
              ),
              child: const Text(
                'Clean surface contrast + ultra-soft shadow without border.',
              ),
            ),
            const SizedBox(height: 16),
            const RCard(
              variant: RCardVariant.tonal,
              header: RBadge(
                label: 'Tonal (Nested Inside Sheet)',
                tone: RBadgeTone.neutral,
              ),
              child: Text('Shadowless tonal block for nested sections.'),
            ),
            const SizedBox(height: 16),
            RCard(
              variant: RCardVariant.outlined,
              onTap: () {},
              header: const RBadge(
                label: 'Outlined (Selected / Flat)',
                tone: RBadgeTone.info,
              ),
              child: const Text('Explicit hairline border when needed.'),
            ),
          ],
        ),
      ),
    ),
  ],
);
