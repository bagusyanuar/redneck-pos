import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rBadgeComponent = WidgetbookComponent(
  name: 'RBadge',
  useCases: [
    WidgetbookUseCase(
      name: 'F&B POS Statuses',
      builder: (context) {
        final variant = context.knobs.object.dropdown<RBadgeVariant>(
          label: 'Variant',
          options: RBadgeVariant.values,
          labelBuilder: (v) => v.name,
        );
        final showDot = context.knobs.boolean(
          label: 'showDot',
          initialValue: true,
        );

        return StoryCenteredPadding(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              RBadge(
                label: 'Lunas',
                tone: RBadgeTone.success,
                variant: variant,
                showDot: showDot,
              ),
              RBadge(
                label: 'Open Bill',
                tone: RBadgeTone.warning,
                variant: variant,
                showDot: showDot,
              ),
              RBadge(
                label: 'Dine-in',
                tone: RBadgeTone.info,
                variant: variant,
                showDot: showDot,
              ),
              RBadge(
                label: 'Takeaway',
                tone: RBadgeTone.teal,
                variant: variant,
                showDot: showDot,
              ),
              RBadge(
                label: 'Void',
                tone: RBadgeTone.error,
                variant: variant,
                showDot: showDot,
              ),
              RBadge(
                label: 'Pro Sync',
                tone: RBadgeTone.primary,
                variant: variant,
                showDot: showDot,
              ),
            ],
          ),
        );
      },
    ),
  ],
);
