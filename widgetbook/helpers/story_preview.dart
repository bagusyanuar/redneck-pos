import 'package:material_ui/material_ui.dart';
import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Centers [child] with standard POS screen padding for Widgetbook previews.
class StoryCenteredPadding extends StatelessWidget {
  const StoryCenteredPadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PosTokens.screenPadding),
        child: child,
      ),
    );
  }
}
