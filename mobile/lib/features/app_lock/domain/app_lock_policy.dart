import '../../../core/text/ascii_digits.dart';

/// App-lock rules (AUTH-02), kept out of widgets so they can be unit tested.
abstract final class AppLockPolicy {
  static const minPinLength = 4;
  static const maxPinLength = 6;

  /// Coming back after at least this long in the background asks for the PIN again.
  static const backgroundTimeout = Duration(seconds: 60);

  /// Wrong PINs allowed before a wait.
  static const freeAttempts = 5;
  static const firstWait = Duration(seconds: 30);
  static const maxWait = Duration(minutes: 15);

  /// Digits only (Urdu keyboards type ۰–۹), at most [maxPinLength].
  static String normalizePin(String input) => asciiDigits(input, max: maxPinLength);

  static bool isValidPin(String pin) =>
      pin.length >= minPinLength && pin.length <= maxPinLength && normalizePin(pin) == pin;

  /// How long to wait after [failedAttempts] wrong PINs in a row: none for the first
  /// [freeAttempts - 1], then 30 s, doubling with each further wrong PIN, up to 15 min.
  static Duration? waitAfter(int failedAttempts) {
    if (failedAttempts < freeAttempts) return null;
    final doublings = failedAttempts - freeAttempts;
    if (doublings >= 5) return maxWait; // 30 s × 2^5 = 16 min, already past the cap
    final wait = firstWait * (1 << doublings);
    return wait > maxWait ? maxWait : wait;
  }

  /// Wrong PINs left before the next wait starts.
  static int attemptsBeforeWait(int failedAttempts) =>
      failedAttempts < freeAttempts ? freeAttempts - failedAttempts : 1;
}
