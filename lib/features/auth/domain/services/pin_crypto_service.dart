import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Pure-Dart cryptographic and validation helper for 6-digit POS PINs and
/// one-time local Recovery Keys (`RDN-XXXX-XXXX`).
///
/// Uses **PBKDF2-HMAC-SHA256** (`15,000` iterations by default) with a
/// versioned storage format (`pbkdf2_sha256$<iterations>$<base64url_digest>`)
/// compatible with Go's `golang.org/x/crypto/pbkdf2` for future Phase 3 sync.
class PinCryptoService {
  PinCryptoService({
    this.iterations = defaultIterations,
    this.useIsolate = true,
    Random? random,
  }) : _random = random ?? Random.secure();

  static const int defaultIterations = 15000;
  static const int maxFailedAttempts = 5;
  static const Duration cooldownDuration = Duration(seconds: 30);

  static const String _hashScheme = 'pbkdf2_sha256';
  static const int _saltByteLength = 16;
  static const int _derivedKeyLength = 32;

  /// Unambiguous recovery key alphabet excluding `0`, `O`, `1`, `I`, and `L`.
  static const String recoveryAlphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

  static final RegExp _pinRegex = RegExp(r'^\d{6}$');
  static final RegExp _normalizedRecoveryRegex = RegExp(
    '^RDN[$recoveryAlphabet]{8}\$',
  );

  final int iterations;
  final bool useIsolate;
  final Random _random;

  /// Generates a 16-byte random salt encoded as base64url.
  String generateSalt() {
    final bytes = Uint8List(_saltByteLength);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return base64UrlEncode(bytes);
  }

  /// Generates a human-friendly recovery key formatted as `RDN-XXXX-XXXX`.
  String generateRecoveryKey() {
    String pick(int count) {
      final buffer = StringBuffer();
      for (var i = 0; i < count; i++) {
        final index = _random.nextInt(recoveryAlphabet.length);
        buffer.write(recoveryAlphabet[index]);
      }
      return buffer.toString();
    }

    return 'RDN-${pick(4)}-${pick(4)}';
  }

  /// Normalizes user recovery key input by uppercasing and stripping spaces
  /// and hyphens (e.g. `" rdn-4k9p-7m2x "` -> `"RDN4K9P7M2X"`).
  String normalizeRecoveryKey(String input) {
    return input.trim().toUpperCase().replaceAll(RegExp(r'[\s-]+'), '');
  }

  /// Returns true when [pin] consists of exactly 6 ASCII numeric digits.
  bool isValidPinFormat(String pin) => _pinRegex.hasMatch(pin);

  /// Returns true when [input] normalizes to `RDN` + 8 valid recovery chars.
  bool isValidRecoveryKeyFormat(String input) {
    final normalized = normalizeRecoveryKey(input);
    return _normalizedRecoveryRegex.hasMatch(normalized);
  }

  /// Detects common trivial 6-digit PINs (all-same digits, consecutive runs,
  /// or simple repeating pairs) for a non-blocking soft security warning.
  bool isWeakPin(String pin) {
    if (!isValidPinFormat(pin)) return false;

    final digits = pin.codeUnits.map((c) => c - 48).toList(growable: false);

    // All identical digits (e.g. 000000, 888888)
    if (digits.every((d) => d == digits.first)) return true;

    // Strictly ascending or descending consecutive digits (e.g. 123456, 654321)
    var isAscending = true;
    var isDescending = true;
    for (var i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] + 1) isAscending = false;
      if (digits[i] != digits[i - 1] - 1) isDescending = false;
    }
    if (isAscending || isDescending) return true;

    // Repeating 2-digit or 3-digit cycles (e.g. 121212, 123123)
    if (pin.substring(0, 2) == pin.substring(2, 4) &&
        pin.substring(2, 4) == pin.substring(4, 6)) {
      return true;
    }
    if (pin.substring(0, 3) == pin.substring(3, 6)) {
      return true;
    }

    return false;
  }

  /// Hashes [secret] with [salt] using PBKDF2-HMAC-SHA256.
  Future<String> hashSecret(String secret, String salt) async {
    final digest = await _deriveKeyBytes(
      secret: secret,
      salt: salt,
      iterations: iterations,
    );
    return '$_hashScheme\$$iterations\$${base64UrlEncode(digest)}';
  }

  /// Verifies [secret] and [salt] against a versioned [storedHash] in
  /// constant time.
  Future<bool> verifySecret({
    required String secret,
    required String salt,
    required String storedHash,
  }) async {
    final parts = storedHash.split(r'$');
    if (parts.length != 3 || parts[0] != _hashScheme) return false;

    final parsedIterations = int.tryParse(parts[1]);
    if (parsedIterations == null || parsedIterations <= 0) return false;

    late final Uint8List expectedBytes;
    try {
      expectedBytes = base64Url.decode(parts[2]);
    } on FormatException {
      return false;
    }

    final actualBytes = await _deriveKeyBytes(
      secret: secret,
      salt: salt,
      iterations: parsedIterations,
    );

    return _constantTimeEquals(actualBytes, expectedBytes);
  }

  Future<Uint8List> _deriveKeyBytes({
    required String secret,
    required String salt,
    required int iterations,
  }) async {
    final secretBytes = Uint8List.fromList(utf8.encode(secret));
    final saltBytes = _decodeSaltBytes(salt);

    if (!useIsolate) {
      return _derivePbkdf2HmacSha256(
        secretBytes: secretBytes,
        saltBytes: saltBytes,
        iterations: iterations,
        keyLength: _derivedKeyLength,
      );
    }

    try {
      return await Isolate.run(
        () => _derivePbkdf2HmacSha256(
          secretBytes: secretBytes,
          saltBytes: saltBytes,
          iterations: iterations,
          keyLength: _derivedKeyLength,
        ),
      );
    } on UnsupportedError {
      // Web or restricted environments where Isolate.run is unavailable.
      return _derivePbkdf2HmacSha256(
        secretBytes: secretBytes,
        saltBytes: saltBytes,
        iterations: iterations,
        keyLength: _derivedKeyLength,
      );
    }
  }

  Uint8List _decodeSaltBytes(String salt) {
    try {
      return base64Url.decode(salt);
    } on FormatException {
      return Uint8List.fromList(utf8.encode(salt));
    }
  }

  bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

Uint8List _derivePbkdf2HmacSha256({
  required Uint8List secretBytes,
  required Uint8List saltBytes,
  required int iterations,
  required int keyLength,
}) {
  final hmac = Hmac(sha256, secretBytes);
  final blockCount = (keyLength + 31) ~/ 32;
  final output = Uint8List(blockCount * 32);

  for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
    final blockInput = Uint8List(saltBytes.length + 4)
      ..setRange(0, saltBytes.length, saltBytes)
      ..[saltBytes.length] = (blockIndex >> 24) & 0xff
      ..[saltBytes.length + 1] = (blockIndex >> 16) & 0xff
      ..[saltBytes.length + 2] = (blockIndex >> 8) & 0xff
      ..[saltBytes.length + 3] = blockIndex & 0xff;

    var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
    final t = Uint8List.fromList(u);

    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }

    output.setRange((blockIndex - 1) * 32, blockIndex * 32, t);
  }

  return Uint8List.sublistView(output, 0, keyLength);
}
