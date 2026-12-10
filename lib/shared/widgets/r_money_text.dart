import 'package:material_ui/material_ui.dart';

/// Displays formatted monetary values with `FontFeature.tabularFigures()` so
/// POS prices, subtotals, and totals align without horizontal jitter.
class RMoneyText extends StatelessWidget {
  const RMoneyText(
    this.amount, {
    this.currencyPrefix = 'Rp ',
    this.showPositiveSign = false,
    this.style,
    this.color,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
    super.key,
  });

  /// Integer amount in the smallest whole currency unit (e.g. IDR `45000`).
  final int amount;
  final String currencyPrefix;
  final bool showPositiveSign;
  final TextStyle? style;
  final Color? color;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  /// Formats [value] with thousand-dot separators (e.g. `45000` -> `Rp 45.000`).
  static String formatRupiah(
    int value, {
    String prefix = 'Rp ',
    bool showPositiveSign = false,
  }) {
    final sign = value < 0 ? '-' : (showPositiveSign && value > 0 ? '+' : '');
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final positionFromEnd = digits.length - i;
      if (i > 0 && positionFromEnd % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return '$sign$prefix$buffer';
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.titleMedium;
    final resolvedStyle = (baseStyle ?? const TextStyle()).copyWith(
      color: color ?? baseStyle?.color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Text(
      formatRupiah(
        amount,
        prefix: currencyPrefix,
        showPositiveSign: showPositiveSign,
      ),
      style: resolvedStyle,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
