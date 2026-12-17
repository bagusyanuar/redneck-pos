import 'package:flutter/services.dart';

/// Formats numeric currency input with Indonesian thousand-dot separators
/// (e.g. `18000` -> `18.000`) while preserving cursor position during edits.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter({this.maxDigits = 10});

  final int maxDigits;

  /// Formats an integer [amount] with thousand-dot separators.
  static String formatAmount(int amount, {int maxDigits = 10}) {
    return formatDigits(amount.abs().toString(), maxDigits: maxDigits);
  }

  /// Strips non-digits, normalizes leading zeros, and inserts thousand dots.
  static String formatDigits(String raw, {int maxDigits = 10}) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';

    final normalized = _stripLeadingZeros(digitsOnly);
    final capped = normalized.length > maxDigits
        ? normalized.substring(0, maxDigits)
        : normalized;
    return _insertThousandDots(capped);
  }

  /// Parses formatted Rupiah input text (e.g. `18.000`) into an integer.
  static int? tryParse(String text) {
    final digitsOnly = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }

  /// Parses formatted Rupiah input text, returning `0` when empty or invalid.
  static int parseOrZero(String text) => tryParse(text) ?? 0;

  static String _stripLeadingZeros(String digits) {
    final stripped = digits.replaceFirst(RegExp(r'^0+'), '');
    return stripped.isEmpty ? '0' : stripped;
  }

  static String _insertThousandDots(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final positionFromEnd = digits.length - i;
      if (i > 0 && positionFromEnd % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static int _countDigitsBeforeOffset(String text, int offset) {
    final safeEnd = offset < 0 ? text.length : offset.clamp(0, text.length);
    var count = 0;
    for (var i = 0; i < safeEnd; i++) {
      final code = text.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        count++;
      }
    }
    return count;
  }

  static int _offsetAfterDigitCount(String formatted, int targetDigits) {
    if (targetDigits <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      final code = formatted.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        seen++;
        if (seen == targetDigits) {
          return i + 1;
        }
      }
    }
    return formatted.length;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawNewDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawNewDigits.isEmpty) {
      return TextEditingValue.empty;
    }

    final rawOldDigits = oldValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    var workingDigits = rawNewDigits;
    var digitsBeforeCursor = _countDigitsBeforeOffset(
      newValue.text,
      newValue.selection.end,
    );

    // Deleting immediately after a '.' separator removes the preceding digit
    // rather than leaving the formatted digits unchanged.
    if (rawNewDigits == rawOldDigits &&
        newValue.text.length < oldValue.text.length &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.baseOffset > 0 &&
        oldValue.selection.baseOffset <= oldValue.text.length &&
        oldValue.text[oldValue.selection.baseOffset - 1] == '.') {
      final oldDigitsBefore = _countDigitsBeforeOffset(
        oldValue.text,
        oldValue.selection.baseOffset,
      );
      if (oldDigitsBefore > 0 && oldDigitsBefore <= rawNewDigits.length) {
        workingDigits =
            rawNewDigits.substring(0, oldDigitsBefore - 1) +
            rawNewDigits.substring(oldDigitsBefore);
        digitsBeforeCursor = oldDigitsBefore - 1;
      }
    }

    if (workingDigits.isEmpty) {
      return TextEditingValue.empty;
    }

    final normalized = _stripLeadingZeros(workingDigits);
    final droppedLeadingZeros = workingDigits.length - normalized.length;
    final adjustedDigitsBeforeCursor =
        (digitsBeforeCursor - droppedLeadingZeros).clamp(0, normalized.length);

    final capped = normalized.length > maxDigits
        ? normalized.substring(0, maxDigits)
        : normalized;
    final targetDigitsBeforeCursor = adjustedDigitsBeforeCursor.clamp(
      0,
      capped.length,
    );

    final formatted = _insertThousandDots(capped);
    final newCursorOffset = _offsetAfterDigitCount(
      formatted,
      targetDigitsBeforeCursor,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursorOffset),
    );
  }
}
