import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Six-dot masked PIN progress indicator with gentle scale pop on digit entry
/// and horizontal shake feedback whenever [shakeVersion] increments.
class PinDotsIndicator extends StatefulWidget {
  const PinDotsIndicator({
    required this.filledCount,
    this.length = 6,
    this.hasError = false,
    this.shakeVersion = 0,
    super.key,
  });

  final int filledCount;
  final int length;
  final bool hasError;
  final int shakeVersion;

  @override
  State<PinDotsIndicator> createState() => _PinDotsIndicatorState();
}

class _PinDotsIndicatorState extends State<PinDotsIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant PinDotsIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeVersion != oldWidget.shakeVersion &&
        widget.shakeVersion > 0) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final offsetX = t == 0
            ? 0.0
            : math.sin(t * math.pi * 4) * (1 - t) * 12.0;
        return Transform.translate(offset: Offset(offsetX, 0), child: child);
      },
      child: Semantics(
        label: '${widget.filledCount} dari ${widget.length} digit PIN terisi',
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              _PinDot(
                isFilled: i < widget.filledCount,
                isActive: i == widget.filledCount,
                hasError: widget.hasError,
                colorScheme: colorScheme,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PinDot extends StatelessWidget {
  const _PinDot({
    required this.isFilled,
    required this.isActive,
    required this.hasError,
    required this.colorScheme,
  });

  final bool isFilled;
  final bool isActive;
  final bool hasError;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final fillColor = hasError
        ? colorScheme.error
        : (isFilled ? colorScheme.primary : colorScheme.surfaceContainerLow);

    final borderColor = hasError
        ? colorScheme.error
        : (isFilled
              ? colorScheme.primary
              : (isActive
                    ? colorScheme.primary.withValues(alpha: 0.55)
                    : colorScheme.outlineVariant));

    return SizedBox(
      width: 18,
      height: 18,
      child: Center(
        child: AnimatedScale(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          scale: isFilled ? 1.125 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: fillColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: borderColor,
                width: isActive ? 1.8 : 1.3,
              ),
              boxShadow: isFilled && !hasError
                  ? [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : const [],
            ),
          ),
        ),
      ),
    );
  }
}
