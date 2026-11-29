import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/db/db_providers.dart';
import '../data/biometric_auth.dart';
import '../data/pin_hasher.dart';
import '../data/pin_store.dart';
import 'app_lock_policy.dart';

/// Result of typing a PIN on the lock screen.
enum PinCheck { ok, wrong, waiting }

/// The app lock on this phone (AUTH-02). Device only; never synced.
class AppLockState {
  const AppLockState({
    required this.ready,
    this.enabled = false,
    this.biometricEnabled = false,
    this.locked = false,
    this.failedAttempts = 0,
    this.retryAt,
  });

  /// False until the saved lock has been read, so nothing shows before we know.
  final bool ready;

  /// A PIN is set.
  final bool enabled;
  final bool biometricEnabled;

  /// The lock screen covers the app.
  final bool locked;
  final int failedAttempts;

  /// Set after too many wrong PINs: no PIN is accepted before then.
  final DateTime? retryAt;

  AppLockState copyWith({
    bool? enabled,
    bool? biometricEnabled,
    bool? locked,
    int? failedAttempts,
    DateTime? Function()? retryAt,
  }) => AppLockState(
    ready: ready,
    enabled: enabled ?? this.enabled,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    locked: locked ?? this.locked,
    failedAttempts: failedAttempts ?? this.failedAttempts,
    retryAt: retryAt == null ? this.retryAt : retryAt(),
  );
}

final pinStoreProvider = Provider<PinStore>(
  (ref) => PinStore(ref.watch(secureStorageProvider), PinHasher()),
);

/// Tests replace this with a fake.
final biometricAuthProvider = Provider<BiometricAuth>((ref) => LocalBiometricAuth());

/// Current time for the lock timers. Tests replace it to move time forward.
final appLockClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final appLockProvider = NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// Locks on cold start and after [AppLockPolicy.backgroundTimeout] in the background, checks the
/// PIN with growing waits after wrong ones, and removes the lock when the user signs out.
class AppLockController extends Notifier<AppLockState> {
  DateTime? _hiddenAt;

  PinStore get _store => ref.read(pinStoreProvider);
  DateTime _now() => ref.read(appLockClockProvider)();

  @override
  AppLockState build() {
    final lifecycle = AppLifecycleListener(onHide: onAppHidden, onShow: onAppShown);
    ref.onDispose(lifecycle.dispose);
    // Signed out (from Home, "Forgot PIN" or a rejected session): the lock goes with the session.
    ref.listen(appSettingsProvider, (_, next) {
      final row = next.value;
      if (row != null && row.currentProfileId == null && state.enabled) unawaited(_clear());
    });
    unawaited(_load());
    return const AppLockState(ready: false);
  }

  Future<void> _load() async {
    var stored = await _store.read();
    final signedIn = (await ref.read(settingsDaoProvider).get()).currentProfileId != null;
    if (stored.hasPin && !signedIn) {
      await _store.clear(); // left over from a session that ended while the app was closed
      stored = StoredLock.none;
    }
    if (!ref.mounted) return;
    state = AppLockState(
      ready: true,
      enabled: stored.hasPin,
      biometricEnabled: stored.hasPin && stored.biometricEnabled,
      locked: stored.hasPin, // cold start
      failedAttempts: stored.failedAttempts,
      retryAt: stored.retryAt,
    );
  }

  /// Whether wrong PINs have paused PIN entry at [now].
  bool isWaiting(DateTime now) {
    final retryAt = state.retryAt;
    return retryAt != null && now.isBefore(retryAt);
  }

  Future<PinCheck> unlockWithPin(String pin) async {
    final now = _now();
    if (isWaiting(now)) return PinCheck.waiting;
    if (await _store.verify(pin)) {
      await _unlocked();
      return PinCheck.ok;
    }
    final failures = state.failedAttempts + 1;
    final wait = AppLockPolicy.waitAfter(failures);
    final retryAt = wait == null ? null : now.add(wait);
    await _store.saveFailures(failures, retryAt);
    if (ref.mounted) state = state.copyWith(failedAttempts: failures, retryAt: () => retryAt);
    return wait == null ? PinCheck.wrong : PinCheck.waiting;
  }

  /// Fingerprint / face, if turned on. [reason] is shown in the system prompt.
  Future<bool> unlockWithBiometric(String reason) async {
    if (!state.biometricEnabled) return false;
    if (!await ref.read(biometricAuthProvider).authenticate(reason)) return false;
    await _unlocked();
    return true;
  }

  /// Turns the lock on with [pin]. The app stays unlocked.
  Future<void> enable(String pin) async {
    await _store.setPin(pin);
    await _store.setBiometric(enabled: false);
    _hiddenAt = null;
    if (ref.mounted) {
      state = state.copyWith(
        enabled: true,
        biometricEnabled: false,
        locked: false,
        failedAttempts: 0,
        retryAt: () => null,
      );
    }
  }

  /// Turning it on asks for a fingerprint or face first, so it is known to work.
  Future<bool> setBiometric({required bool enabled, required String reason}) async {
    if (!state.enabled) return false;
    if (enabled && !await ref.read(biometricAuthProvider).authenticate(reason)) return false;
    await _store.setBiometric(enabled: enabled);
    if (ref.mounted) state = state.copyWith(biometricEnabled: enabled);
    return true;
  }

  /// Turns the lock off if [pin] is right.
  Future<bool> disable(String pin) async {
    if (!await _store.verify(pin)) return false;
    await _clear();
    return true;
  }

  /// "Forgot PIN": signs out, which removes the lock. The user signs in again to set a new one.
  Future<void> forgotPin() async {
    await ref.read(authRepositoryProvider).signOut();
    await _clear();
  }

  void onAppHidden() {
    if (state.enabled && !state.locked) _hiddenAt = _now();
  }

  void onAppShown() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null || !state.enabled) return;
    if (_now().difference(hiddenAt) >= AppLockPolicy.backgroundTimeout) {
      state = state.copyWith(locked: true);
    }
  }

  Future<void> _unlocked() async {
    await _store.saveFailures(0, null);
    if (ref.mounted) state = state.copyWith(locked: false, failedAttempts: 0, retryAt: () => null);
  }

  Future<void> _clear() async {
    await _store.clear();
    _hiddenAt = null;
    if (ref.mounted) state = const AppLockState(ready: true);
  }
}
