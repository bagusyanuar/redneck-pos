import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/features/auth/domain/services/pin_crypto_service.dart';

void main() {
  group('PinCryptoService', () {
    late PinCryptoService crypto;

    setUp(() {
      crypto = PinCryptoService(
        iterations: 1500,
        useIsolate: false,
        random: Random(42),
      );
    });

    test(
      'hashes and verifies secrets using versioned PBKDF2-HMAC-SHA256',
      () async {
        final salt = crypto.generateSalt();
        final hash = await crypto.hashSecret('482917', salt);

        expect(hash, startsWith(r'pbkdf2_sha256$1500$'));
        expect(
          await crypto.verifySecret(
            secret: '482917',
            salt: salt,
            storedHash: hash,
          ),
          isTrue,
        );
        expect(
          await crypto.verifySecret(
            secret: '482918',
            salt: salt,
            storedHash: hash,
          ),
          isFalse,
        );
        expect(
          await crypto.verifySecret(
            secret: '482917',
            salt: 'different-salt',
            storedHash: hash,
          ),
          isFalse,
        );
      },
    );

    test('verifies legacy iteration count embedded in stored hash', () async {
      final legacyCrypto = PinCryptoService(iterations: 200, useIsolate: false);
      final salt = legacyCrypto.generateSalt();
      final legacyHash = await legacyCrypto.hashSecret('938271', salt);

      expect(legacyHash, startsWith(r'pbkdf2_sha256$200$'));
      expect(
        await crypto.verifySecret(
          secret: '938271',
          salt: salt,
          storedHash: legacyHash,
        ),
        isTrue,
      );
    });

    test('validates 6-digit PIN format and detects weak patterns', () {
      expect(crypto.isValidPinFormat('482917'), isTrue);
      expect(crypto.isValidPinFormat('12345'), isFalse);
      expect(crypto.isValidPinFormat('12345a'), isFalse);

      expect(crypto.isWeakPin('000000'), isTrue);
      expect(crypto.isWeakPin('123456'), isTrue);
      expect(crypto.isWeakPin('654321'), isTrue);
      expect(crypto.isWeakPin('121212'), isTrue);
      expect(crypto.isWeakPin('123123'), isTrue);
      expect(crypto.isWeakPin('482917'), isFalse);
    });

    test('generates unambiguous recovery keys and normalizes input', () {
      for (var i = 0; i < 30; i++) {
        final key = crypto.generateRecoveryKey();
        expect(
          key,
          matches(RegExp(r'^RDN-[2-9A-HJ-KM-NP-Z]{4}-[2-9A-HJ-KM-NP-Z]{4}$')),
        );
        expect(key.contains(RegExp(r'[0O1IL]')), isFalse);
        expect(crypto.isValidRecoveryKeyFormat(key), isTrue);
      }

      expect(crypto.normalizeRecoveryKey(' rdn-4k9p-7m2x '), 'RDN4K9P7M2X');
      expect(crypto.isValidRecoveryKeyFormat('rdn 4k9p 7m2x'), isTrue);
      expect(crypto.isValidRecoveryKeyFormat('RDN-0O1I-L234'), isFalse);
    });
  });
}
