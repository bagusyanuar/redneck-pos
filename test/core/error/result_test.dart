import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/core/error/failure.dart';
import 'package:redneck_pos/core/error/result.dart';

void main() {
  group('Result', () {
    test('Success exposes data and invokes onSuccess in fold', () {
      const result = Success<String>('ok');

      expect(result.isSuccess, isTrue);
      expect(result.isErr, isFalse);
      expect(result.dataOrNull, 'ok');
      expect(result.failureOrNull, isNull);

      final folded = result.fold(
        onSuccess: (data) => 'value:$data',
        onError: (failure) => 'err:${failure.message}',
      );
      expect(folded, 'value:ok');
    });

    test('Err exposes failure and invokes onError in fold', () {
      const failure = AuthFailure(
        'PIN salah',
        code: 'invalid_pin',
        remainingCooldownSeconds: 30,
      );
      const result = Err<String>(failure);

      expect(result.isSuccess, isFalse);
      expect(result.isErr, isTrue);
      expect(result.dataOrNull, isNull);
      expect(result.failureOrNull, failure);
      expect(failure.remainingCooldownSeconds, 30);

      final folded = result.fold(
        onSuccess: (data) => 'value:$data',
        onError: (err) => 'err:${err.message}',
      );
      expect(folded, 'err:PIN salah');
    });
  });
}
