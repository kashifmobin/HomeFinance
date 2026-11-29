import 'dart:async';

import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/app_lock_controller.dart';
import '../domain/app_lock_policy.dart';
import 'pin_field.dart';

/// Covers the app until the PIN (or fingerprint / face) is given. Shown by [AppLockGate].
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _startTickerIfWaiting();
    // Offer fingerprint / face straight away; the PIN stays available underneath.
    if (ref.read(appLockProvider).biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pin.dispose();
    super.dispose();
  }

  DateTime _now() => ref.read(appLockClockProvider)();

  /// Redraws the countdown every second while PIN entry is paused.
  void _startTickerIfWaiting() {
    _ticker?.cancel();
    if (!ref.read(appLockProvider.notifier).isWaiting(_now())) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (!ref.read(appLockProvider.notifier).isWaiting(_now())) t.cancel();
      setState(() {});
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final pin = _pin.text;
    if (!AppLockPolicy.isValidPin(pin)) {
      setState(() => _error = l10n.appLockPinInvalid);
      return;
    }
    setState(() => _busy = true);
    final result = await ref.read(appLockProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;
    _pin.clear();
    setState(() {
      _busy = false;
      _error = switch (result) {
        PinCheck.ok => null,
        PinCheck.wrong => l10n.lockWrongPin(
          AppLockPolicy.attemptsBeforeWait(ref.read(appLockProvider).failedAttempts),
        ),
        PinCheck.waiting => null, // the countdown message takes over
      };
    });
    if (result == PinCheck.waiting) {
      _startTickerIfWaiting();
      // Said once; the countdown below changes every second, so it is not a live region.
      final wait = _waitText(l10n);
      if (wait != null) {
        unawaited(
          SemanticsService.sendAnnouncement(View.of(context), wait, Directionality.of(context)),
        );
      }
    }
  }

  Future<void> _biometric() async {
    if (_busy || !mounted) return;
    final reason = AppLocalizations.of(context).lockBiometricReason;
    setState(() => _busy = true);
    await ref.read(appLockProvider.notifier).unlockWithBiometric(reason);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgotPin() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.lockForgotTitle),
        content: Text(l10n.lockForgotBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.lockForgotCancel),
          ),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.signOut)),
        ],
      ),
    );
    if (confirmed ?? false) await ref.read(appLockProvider.notifier).forgotPin();
  }

  String? _waitText(AppLocalizations l10n) {
    final retryAt = ref.read(appLockProvider).retryAt;
    final now = _now();
    if (retryAt == null || !now.isBefore(retryAt)) return null;
    final seconds = (retryAt.difference(now).inMilliseconds / 1000).ceil();
    return seconds < 120
        ? l10n.lockWaitSeconds(seconds)
        : l10n.lockWaitMinutes((seconds / 60).ceil());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final lock = ref.watch(appLockProvider);
    final wait = _waitText(l10n);
    // The field stays enabled while a PIN is checked so it keeps focus and the keyboard.
    final canType = wait == null;
    final message = wait ?? _error;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.gutterMobile,
                AppSpace.s10,
                AppSpace.gutterMobile,
                AppSpace.s6,
              ),
              children: [
                Icon(Icons.lock_outline, size: 40, color: colors.accent),
                const SizedBox(height: AppSpace.s4),
                Semantics(
                  header: true,
                  child: Text(l10n.lockTitle, style: text.titleLarge, textAlign: TextAlign.center),
                ),
                const SizedBox(height: AppSpace.s6),
                PinField(
                  controller: _pin,
                  label: l10n.lockPinLabel,
                  enabled: canType,
                  // Don't pop the keyboard over the fingerprint prompt.
                  autofocus: !lock.biometricEnabled,
                  onSubmitted: (_) => _submit(),
                ),
                if (message != null)
                  Semantics(
                    liveRegion: wait == null,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(top: AppSpace.s2),
                      child: Text(message, style: text.bodyMedium?.copyWith(color: colors.danger)),
                    ),
                  ),
                const SizedBox(height: AppSpace.s4),
                FilledButton(
                  onPressed: canType && !_busy ? _submit : null,
                  child: Text(l10n.lockUnlock),
                ),
                if (lock.biometricEnabled) ...[
                  const SizedBox(height: AppSpace.s2),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _biometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n.lockUseBiometric),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                TextButton(onPressed: _busy ? null : _forgotPin, child: Text(l10n.lockForgotPin)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
