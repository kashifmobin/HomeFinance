import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/api/api_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_failure.dart';
import '../domain/sign_in_input.dart';
import 'auth_widgets.dart';

/// Email sign-in (sends a code), plus Google when this build has a Google client id.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

enum _Busy { none, email, google }

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  _Busy _busy = _Busy.none;
  String? _fieldError;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final l10n = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (!SignInInput.isValidEmail(email)) {
      setState(() => _fieldError = l10n.signInEmailInvalid);
      return;
    }
    setState(() {
      _busy = _Busy.email;
      _fieldError = null;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestCode(email);
      if (mounted) await context.push(AppRoutes.signInCode, extra: email);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.failure == AuthFailure.invalidEmail) {
          _fieldError = l10n.signInEmailInvalid;
        } else {
          _error = authFailureText(l10n, e.failure);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  Future<void> _google() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = _Busy.google;
      _error = null;
    });
    try {
      // On success the router moves to Home (the signed-in profile is saved locally).
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = authFailureText(l10n, e.failure));
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final hasGoogle = ref.watch(authRepositoryProvider).hasGoogle;
    final idle = _busy == _Busy.none;

    return AuthPage(
      actions: [
        IconButton(
          icon: const Icon(Icons.translate),
          tooltip: l10n.languageTooltip,
          onPressed: () => context.push(AppRoutes.language),
        ),
      ],
      children: [
        Semantics(header: true, child: Text(l10n.signInTitle, style: text.headlineMedium)),
        const SizedBox(height: AppSpace.s2),
        Text(l10n.signInBody, style: text.bodyLarge?.copyWith(color: colors.inkMuted)),
        const SizedBox(height: AppSpace.s6),
        TextField(
          controller: _email,
          enabled: idle,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          textInputAction: TextInputAction.send,
          // Email addresses read left to right, also in Urdu.
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: l10n.signInEmailLabel, errorText: _fieldError),
          onSubmitted: (_) => _sendCode(),
        ),
        const SizedBox(height: AppSpace.s4),
        BusyFilledButton(
          label: l10n.signInSendCode,
          busy: _busy == _Busy.email,
          onPressed: idle ? _sendCode : null,
        ),
        if (hasGoogle) ...[
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.s4),
                child: Text(
                  l10n.signInOr,
                  style: text.bodyMedium?.copyWith(color: colors.inkMuted),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          OutlinedButton(
            onPressed: idle ? _google : null,
            child: _busy == _Busy.google
                ? Semantics(
                    label: l10n.signInGoogle,
                    child: const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Text(l10n.signInGoogle),
          ),
        ],
        if (_error != null) AuthMessage(_error!),
      ],
    );
  }
}
