import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_skeleton.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rSkeletonComponent = WidgetbookComponent(
  name: 'RSkeleton',
  useCases: [
    WidgetbookUseCase(
      name: 'POS Loading List',
      builder: (context) => const StoryCenteredPadding(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [RSkeletonCard(), SizedBox(height: 12), RSkeletonCard()],
        ),
      ),
    ),
  ],
);
