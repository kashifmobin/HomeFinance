import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Hashes the app-lock PIN with PBKDF2-HMAC-SHA256 and a random salt. The PIN itself is never
/// stored. The encoded form carries its own iteration count, so it can be raised later without
/// breaking PINs that are already set:
/// `pbkdf2-sha256$<iterations>$<salt base64>$<hash base64>`.
class PinHasher {
  PinHasher({this.iterations = defaultIterations, Random? random})
    : _random = random ?? Random.secure();

  /// A 4–6 digit PIN has at most a million values, so no round count stops an offline guess;
  /// the real protection is that the hash lives in Keystore/Keychain-backed storage and the
  /// lock screen's growing waits. The rounds only add cost, and must keep unlocking quick in
  /// pure Dart (about 150 ms on a desktop; 60,000 rounds took about 0.9 s there).
  static const defaultIterations = 10000;
  static const _scheme = 'pbkdf2-sha256';
  static const _saltBytes = 16;
  static const _hashBits = 256;

  final int iterations;
  final Random _random;

  Future<String> hash(String pin) async {
    final salt = List<int>.generate(_saltBytes, (_) => _random.nextInt(256));
    final derived = await _derive(pin, salt, iterations);
    return [_scheme, '$iterations', base64Encode(salt), base64Encode(derived)].join(r'$');
  }

  /// Whether [pin] matches [encoded]. False for anything malformed.
  Future<bool> verify(String pin, String encoded) async {
    final parts = encoded.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds < 1) return false;
    final List<int> salt;
    final List<int> expected;
    try {
      salt = base64Decode(parts[2]);
      expected = base64Decode(parts[3]);
    } on FormatException {
      return false;
    }
    return _constantTimeEquals(await _derive(pin, salt, rounds), expected);
  }

  static Future<List<int>> _derive(String pin, List<int> salt, int rounds) async {
    final algorithm = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: _hashBits);
    final key = await algorithm.deriveKeyFromPassword(password: pin, nonce: salt);
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
