import 'package:local_auth/local_auth.dart';

/// Fingerprint / face unlock. The PIN is always the fallback, so this is biometric only.
abstract interface class BiometricAuth {
  /// Whether the phone has fingerprint or face unlock set up.
  Future<bool> isAvailable();

  /// Shows the system prompt with [reason]. False when cancelled, failed or unavailable.
  Future<bool> authenticate(String reason);
}

/// [BiometricAuth] on `local_auth` (Android BiometricPrompt, iOS Face ID / Touch ID).
class LocalBiometricAuth implements BiometricAuth {
  LocalBiometricAuth([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false; // LocalAuthException, PlatformException, or no plugin (tests)
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true);
    } on Exception {
      return false; // LocalAuthException, PlatformException, or no plugin (tests)
    }
  }
}
