import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/api/api_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_failure.dart';
import '../domain/sign_in_input.dart';
import 'auth_widgets.dart';

/// Type the 6-digit code from the email. Signs in as soon as all 6 digits are there.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key, required this.email});

  final String email;

  /// The server throttles resends; wait this long before offering another code.
  static const resendAfter = Duration(seconds: 60);

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _fieldError;
  String? _message;
  bool _messageIsError = true;
  int _secondsLeft = CodeScreen.resendAfter.inSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = CodeScreen.resendAfter.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context);
    final code = _code.text;
    if (code.length != SignInInput.codeLength) {
      setState(() => _fieldError = l10n.codeIncomplete);
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = null;
      _message = null;
    });
    try {
      // On success the router moves to Home (the signed-in profile is saved locally).
      await ref.read(authRepositoryProvider).verifyCode(widget.email, code);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.failure == AuthFailure.invalidCode) {
          _fieldError = l10n.authErrorInvalidCode;
          _code.clear();
        } else {
          _message = authFailureText(l10n, e.failure);
          _messageIsError = true;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
      _fieldError = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestCode(widget.email);
      if (!mounted) return;
      _code.clear();
      _startCountdown();
      setState(() {
        _message = l10n.codeResent;
        _messageIsError = false;
      });
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _message = authFailureText(l10n, e.failure);
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final canResend = _secondsLeft <= 0 && !_busy;

    return AuthPage(
      children: [
        Semantics(header: true, child: Text(l10n.codeTitle, style: text.headlineMedium)),
        const SizedBox(height: AppSpace.s2),
        Text(
          // Isolate the address as left-to-right (LRI ... PDI) so it reads correctly in Urdu.
          l10n.codeBody('$_lri${widget.email}$_pdi'),
          style: text.bodyLarge?.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppSpace.s6),
        TextField(
          controller: _code,
          enabled: !_busy,
          autofocus: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [_CodeFormatter()],
          textDirection: TextDirection.ltr,
          style: text.headlineMedium?.copyWith(letterSpacing: 8),
          decoration: InputDecoration(labelText: l10n.codeLabel, errorText: _fieldError),
          onChanged: (value) {
            if (value.length == SignInInput.codeLength) _verify();
          },
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: AppSpace.s4),
        BusyFilledButton(label: l10n.codeVerify, busy: _busy, onPressed: _verify),
        if (_message != null) AuthMessage(_message!, isError: _messageIsError),
        const SizedBox(height: AppSpace.s4),
        TextButton(
          onPressed: canResend ? _resend : null,
          child: Text(_secondsLeft > 0 ? l10n.codeResendIn(_secondsLeft) : l10n.codeResend),
        ),
        TextButton(
          onPressed: _busy ? null : () => context.pop(),
          child: Text(l10n.codeChangeEmail),
        ),
      ],
    );
  }
}

/// Unicode left-to-right isolate and pop-directional-isolate.
final _lri = String.fromCharCode(0x2066);
final _pdi = String.fromCharCode(0x2069);

/// Digits only (Urdu digits become 0-9), at most 6.
class _CodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = SignInInput.normalizeCode(newValue.text);
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
