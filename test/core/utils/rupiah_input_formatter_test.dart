import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/utils/rupiah_input_formatter.dart';

void main() {
  group('RupiahInputFormatter', () {
    const formatter = RupiahInputFormatter();

    test('formats amounts and parses formatted strings back to int', () {
      expect(RupiahInputFormatter.formatAmount(0), '0');
      expect(RupiahInputFormatter.formatAmount(500), '500');
      expect(RupiahInputFormatter.formatAmount(18000), '18.000');
      expect(RupiahInputFormatter.formatAmount(1250000), '1.250.000');

      expect(RupiahInputFormatter.tryParse(''), isNull);
      expect(RupiahInputFormatter.tryParse('18.000'), 18000);
      expect(RupiahInputFormatter.tryParse('1.250.000'), 1250000);
      expect(RupiahInputFormatter.parseOrZero(''), 0);
      expect(RupiahInputFormatter.parseOrZero('3.000'), 3000);
    });

    test('formats typing at end and keeps cursor at end', () {
      const oldValue = TextEditingValue(
        text: '1.800',
        selection: TextSelection.collapsed(offset: 5),
      );
      const newValue = TextEditingValue(
        text: '1.8000',
        selection: TextSelection.collapsed(offset: 6),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '18.000');
      expect(result.selection.baseOffset, 6);
    });

    test('preserves cursor position when inserting digits in the middle', () {
      // '18.000' -> insert '5' after '8' => '185.|000'
      const oldValue = TextEditingValue(
        text: '18.000',
        selection: TextSelection.collapsed(offset: 2),
      );
      const newValue = TextEditingValue(
        text: '185.000',
        selection: TextSelection.collapsed(offset: 3),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '185.000');
      expect(result.selection.baseOffset, 3);
    });

    test('deletes preceding digit when backspacing right after a dot', () {
      // '18.|000' -> backspace deletes '.' in raw edit -> should remove '8' -> '1|.000'
      const oldValue = TextEditingValue(
        text: '18.000',
        selection: TextSelection.collapsed(offset: 3),
      );
      const newValue = TextEditingValue(
        text: '18000',
        selection: TextSelection.collapsed(offset: 2),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '1.000');
      expect(result.selection.baseOffset, 1);
    });

    test('normalizes leading zeros and respects maxDigits cap', () {
      final zeroResult = formatter.formatEditUpdate(
        const TextEditingValue(text: '0'),
        const TextEditingValue(
          text: '05',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(zeroResult.text, '5');
      expect(zeroResult.selection.baseOffset, 1);

      const cappedFormatter = RupiahInputFormatter(maxDigits: 6);
      final cappedResult = cappedFormatter.formatEditUpdate(
        const TextEditingValue(text: '123.456'),
        const TextEditingValue(
          text: '123.4567',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(cappedResult.text, '123.456');
      expect(cappedResult.selection.baseOffset, 7);
    });
  });
}
