import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:home_ledger/features/app_lock/data/biometric_auth.dart';
import 'package:home_ledger/features/app_lock/data/pin_hasher.dart';
import 'package:home_ledger/features/app_lock/data/pin_store.dart';

/// Few rounds so tests stay fast; the format and checks are the same as production.
PinHasher fastPinHasher() => PinHasher(iterations: 10);

PinStore fastPinStore() => PinStore(const FlutterSecureStorage(), fastPinHasher());

/// Secure-storage contents for an app lock with [pin] already set.
Future<Map<String, String>> lockedStorage(String pin, {bool biometric = false}) async => {
  'app_lock.pin_hash': await fastPinHasher().hash(pin),
  if (biometric) 'app_lock.biometric': 'true',
};

/// Fingerprint / face without a device: answers with [succeeds] and counts prompts.
class FakeBiometric implements BiometricAuth {
  FakeBiometric({this.available = true, this.succeeds = true});

  bool available;
  bool succeeds;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return available && succeeds;
  }
}

/// A clock tests move by hand.
class TestClock {
  TestClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 11, 21, 9);

  DateTime now;

  DateTime call() => now;

  void advance(Duration d) => now = now.add(d);
}
