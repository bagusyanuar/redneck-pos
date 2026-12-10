import 'package:widgetbook/widgetbook.dart';

import 'r_badge_story.dart';
import 'r_bottom_sheet_story.dart';
import 'r_button_story.dart';
import 'r_card_story.dart';
import 'r_checkbox_story.dart';
import 'r_chip_story.dart';
import 'r_confirm_dialog_story.dart';
import 'r_empty_state_story.dart';
import 'r_list_tile_story.dart';
import 'r_money_text_story.dart';
import 'r_numpad_story.dart';
import 'r_password_field_story.dart';
import 'r_quantity_stepper_story.dart';
import 'r_radio_story.dart';
import 'r_segmented_control_story.dart';
import 'r_select_field_story.dart';
import 'r_skeleton_story.dart';
import 'r_sticky_cart_bar_story.dart';
import 'r_switch_story.dart';
import 'r_text_field_story.dart';
import 'r_toast_story.dart';

final WidgetbookFolder sharedWidgetsFolder = WidgetbookFolder(
  name: 'Shared UI Kit (R)',
  children: [
    rButtonComponent,
    rCardComponent,
    rListTileComponent,
    rTextFieldComponent,
    rPasswordFieldComponent,
    rSelectFieldComponent,
    rBadgeComponent,
    rChipComponent,
    rSegmentedControlComponent,
    rSwitchComponent,
    rRadioComponent,
    rCheckboxComponent,
    rQuantityStepperComponent,
    rNumpadComponent,
    rMoneyTextComponent,
    rStickyCartBarComponent,
    rBottomSheetComponent,
    rConfirmDialogComponent,
    rToastComponent,
    rSkeletonComponent,
    rEmptyStateComponent,
  ],
);
