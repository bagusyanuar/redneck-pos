import 'package:material_ui/material_ui.dart';

import 'package:redneck_pos/core/theme/pos_tokens.dart';

/// Soft pulsing loading placeholder replacing bare spinners for async menu
/// grids and order lists.
class RSkeleton extends StatefulWidget {
  const RSkeleton({
    this.width,
    this.height = 16,
    this.borderRadius = PosTokens.controlRadiusSmall,
    this.shape = BoxShape.rectangle,
    super.key,
  });

  /// Convenience circular skeleton for avatars and icon thumbnails.
  const RSkeleton.circle({double size = 40, super.key})
    : width = size,
      height = size,
      borderRadius = PosTokens.pillRadius,
      shape = BoxShape.circle;

  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  @override
  State<RSkeleton> createState() => _RSkeletonState();
}

class _RSkeletonState extends State<RSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final startColor = colorScheme.surfaceContainerLow;
    final endColor = colorScheme.surfaceContainerHighest;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(startColor, endColor, _controller.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Pre-composed POS card skeleton matching a standard menu/order item layout.
class RSkeletonCard extends StatelessWidget {
  const RSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(PosTokens.cardPadding),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(PosTokens.cardRadius),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              RSkeleton(width: 72, height: 22, borderRadius: 999),
              Spacer(),
              RSkeleton(width: 64, height: 22, borderRadius: 999),
            ],
          ),
          SizedBox(height: 12),
          RSkeleton(width: 180, height: 18),
          SizedBox(height: 8),
          RSkeleton(width: 120, height: 14),
        ],
      ),
    );
  }
}
