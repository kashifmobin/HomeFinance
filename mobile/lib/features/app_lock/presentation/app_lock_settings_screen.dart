import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/app_lock_controller.dart';
import '../domain/app_lock_policy.dart';
import 'pin_field.dart';

enum _Step { overview, newPin, confirmPin }

/// Turn the app lock on (PIN typed twice), allow fingerprint / face, or turn it off (AUTH-02).
class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  ConsumerState<AppLockSettingsScreen> createState() => _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends ConsumerState<AppLockSettingsScreen> {
  final _pin = TextEditingController();
  _Step _step = _Step.overview;
  String _newPin = '';
  String? _error;
  bool _busy = false;
  late final Future<bool> _biometricAvailable = ref.read(biometricAuthProvider).isAvailable();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _go(_Step step, {String? error}) {
    _pin.clear();
    setState(() {
      _step = step;
      _error = error;
    });
  }

  void _next() {
    if (!AppLockPolicy.isValidPin(_pin.text)) {
      setState(() => _error = AppLocalizations.of(context).appLockPinInvalid);
      return;
    }
    _newPin = _pin.text;
    _go(_Step.confirmPin);
  }

  Future<void> _turnOn() async {
    final l10n = AppLocalizations.of(context);
    if (_pin.text != _newPin) {
      _newPin = '';
      _go(_Step.newPin, error: l10n.appLockPinMismatch);
      return;
    }
    setState(() => _busy = true);
    await ref.read(appLockProvider.notifier).enable(_newPin);
    _newPin = '';
    if (!mounted) return;
    setState(() => _busy = false);
    _go(_Step.overview);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.appLockTurnedOn)));
  }

  Future<void> _setBiometric(bool enabled) async {
    final reason = AppLocalizations.of(context).lockBiometricReason;
    setState(() => _busy = true);
    await ref.read(appLockProvider.notifier).setBiometric(enabled: enabled, reason: reason);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _turnOff() async {
    final l10n = AppLocalizations.of(context);
    final turnedOff = await showDialog<bool>(
      context: context,
      builder: (context) => const _TurnOffDialog(),
    );
    if ((turnedOff ?? false) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.appLockTurnedOff)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final lock = ref.watch(appLockProvider);

    final children = <Widget>[
      Text(l10n.appLockIntro, style: text.bodyLarge?.copyWith(color: colors.inkMuted)),
      const SizedBox(height: AppSpace.s6),
      if (lock.enabled) ...[
        Row(
          children: [
            Icon(Icons.lock_outline, color: colors.success),
            const SizedBox(width: AppSpace.s2),
            Expanded(child: Text(l10n.appLockOnStatus, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        FutureBuilder<bool>(
          future: _biometricAvailable,
          builder: (context, snapshot) {
            final available = snapshot.data ?? false;
            return SwitchListTile(
              contentPadding: EdgeInsetsDirectional.zero,
              title: Text(l10n.appLockBiometricSwitch),
              subtitle: available ? null : Text(l10n.appLockBiometricUnavailable),
              value: lock.biometricEnabled,
              onChanged: available && !_busy ? _setBiometric : null,
            );
          },
        ),
        const SizedBox(height: AppSpace.s6),
        OutlinedButton(onPressed: _busy ? null : _turnOff, child: Text(l10n.appLockTurnOff)),
      ] else
        ...switch (_step) {
          _Step.overview => [
            FilledButton(onPressed: () => _go(_Step.newPin), child: Text(l10n.appLockSetPin)),
          ],
          _Step.newPin => [
            PinField(
              key: const ValueKey('new-pin'),
              controller: _pin,
              label: l10n.appLockNewPinLabel,
              errorText: _error,
              onSubmitted: (_) => _next(),
            ),
            const SizedBox(height: AppSpace.s4),
            FilledButton(onPressed: _next, child: Text(l10n.appLockNext)),
          ],
          _Step.confirmPin => [
            PinField(
              key: const ValueKey('confirm-pin'),
              controller: _pin,
              label: l10n.appLockConfirmPinLabel,
              errorText: _error,
              enabled: !_busy,
              onSubmitted: (_) => _turnOn(),
            ),
            const SizedBox(height: AppSpace.s4),
            FilledButton(onPressed: _busy ? null : _turnOn, child: Text(l10n.appLockTurnOn)),
          ],
        },
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appLockTitle)),
      body: SafeArea(
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.gutterMobile,
                AppSpace.s4,
                AppSpace.gutterMobile,
                AppSpace.s6,
              ),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks for the current PIN; pops true once the lock is off.
class _TurnOffDialog extends ConsumerStatefulWidget {
  const _TurnOffDialog();

  @override
  ConsumerState<_TurnOffDialog> createState() => _TurnOffDialogState();
}

class _TurnOffDialogState extends ConsumerState<_TurnOffDialog> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final ok = await ref.read(appLockProvider.notifier).disable(_pin.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    _pin.clear();
    setState(() {
      _busy = false;
      _error = l10n.appLockWrongPin;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.appLockTurnOffTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.appLockTurnOffBody),
          const SizedBox(height: AppSpace.s4),
          PinField(
            controller: _pin,
            label: l10n.lockPinLabel,
            errorText: _error,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.appLockKeepOn),
        ),
        FilledButton(onPressed: _busy ? null : _submit, child: Text(l10n.appLockTurnOffConfirm)),
      ],
    );
  }
}
