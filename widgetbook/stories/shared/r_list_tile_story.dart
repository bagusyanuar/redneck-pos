import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/shared/widgets/r_badge.dart';
import 'package:redneck_pos/shared/widgets/r_card.dart';
import 'package:redneck_pos/shared/widgets/r_list_tile.dart';
import 'package:redneck_pos/shared/widgets/r_money_text.dart';
import 'package:widgetbook/widgetbook.dart';

import '../../helpers/story_preview.dart';

final WidgetbookComponent rListTileComponent = WidgetbookComponent(
  name: 'RListTile',
  useCases: [
    WidgetbookUseCase(
      name: 'POS Settings & Transactions',
      builder: (context) => StoryCenteredPadding(
        child: RCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RListTile(
                leading: const Icon(LucideIcons.printer),
                title: 'Printer Thermal Bluetooth',
                subtitle: 'RPP02N-58mm · Terhubung',
                trailing: const RBadge(
                  label: 'Siap',
                  tone: RBadgeTone.success,
                  showDot: true,
                ),
                showChevron: true,
                showDivider: true,
                onTap: () {},
              ),
              RListTile(
                leading: const Icon(LucideIcons.receipt),
                title: '#K1-261210-014 · Meja 4',
                subtitle: 'QRIS · 14:20 WIB',
                trailing: const RMoneyText(78000),
                showChevron: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    ),
  ],
);
