import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'pin_hasher.dart';

/// What the app lock has saved on this phone.
class StoredLock {
  const StoredLock({
    required this.hasPin,
    required this.biometricEnabled,
    required this.failedAttempts,
    this.retryAt,
  });

  static const none = StoredLock(hasPin: false, biometricEnabled: false, failedAttempts: 0);

  final bool hasPin;
  final bool biometricEnabled;

  /// Wrong PINs in a row since the last unlock.
  final int failedAttempts;

  /// No PIN is accepted before this time (after too many wrong ones).
  final DateTime? retryAt;
}

/// Keeps the app-lock settings in secure storage (Keystore / Keychain), never in the local
/// database: only a salted PIN hash, the biometric choice and the wrong-PIN counter. Device only,
/// never synced or uploaded. The counter is stored too, so closing the app doesn't reset it.
class PinStore {
  PinStore(this._storage, this._hasher);

  final FlutterSecureStorage _storage;
  final PinHasher _hasher;

  static const _pinHash = 'app_lock.pin_hash';
  static const _biometric = 'app_lock.biometric';
  static const _failed = 'app_lock.failed_attempts';
  static const _retryAt = 'app_lock.retry_at';

  Future<StoredLock> read() async {
    final values = await _storage.readAll();
    return StoredLock(
      hasPin: values[_pinHash] != null,
      biometricEnabled: values[_biometric] == 'true',
      failedAttempts: int.tryParse(values[_failed] ?? '') ?? 0,
      retryAt: DateTime.tryParse(values[_retryAt] ?? ''),
    );
  }

  /// Sets a new PIN and clears the wrong-PIN counter.
  Future<void> setPin(String pin) async {
    await _storage.write(key: _pinHash, value: await _hasher.hash(pin));
    await saveFailures(0, null);
  }

  Future<bool> verify(String pin) async {
    final encoded = await _storage.read(key: _pinHash);
    return encoded != null && await _hasher.verify(pin, encoded);
  }

  Future<void> setBiometric({required bool enabled}) =>
      _storage.write(key: _biometric, value: '$enabled');

  Future<void> saveFailures(int count, DateTime? retryAt) async {
    await _storage.write(key: _failed, value: '$count');
    if (retryAt == null) {
      await _storage.delete(key: _retryAt);
    } else {
      await _storage.write(key: _retryAt, value: retryAt.toUtc().toIso8601String());
    }
  }

  /// Removes the lock completely (turned off, or the user signed out).
  Future<void> clear() async {
    for (final key in const [_pinHash, _biometric, _failed, _retryAt]) {
      await _storage.delete(key: key);
    }
  }
}
