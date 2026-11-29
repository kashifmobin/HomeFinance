import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/auth_failure.dart';

/// Localized text for a sign-in failure.
String authFailureText(AppLocalizations l10n, AuthFailure failure) => switch (failure) {
  AuthFailure.invalidEmail => l10n.signInEmailInvalid,
  AuthFailure.invalidCode => l10n.authErrorInvalidCode,
  AuthFailure.accountLocked => l10n.authErrorLocked,
  AuthFailure.tooManyRequests => l10n.authErrorTooMany,
  AuthFailure.emailUnavailable => l10n.authErrorEmailUnavailable,
  AuthFailure.network => l10n.authErrorNetwork,
  AuthFailure.google => l10n.authErrorGoogle,
  AuthFailure.unknown => l10n.authErrorUnknown,
};

/// Page frame for the sign-in screens: one readable column, capped in width on tablets.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.children, this.actions = const []});

  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: actions),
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

/// A message that screen readers announce when it appears (errors, "code sent").
class AuthMessage extends StatelessWidget {
  const AuthMessage(this.text, {super.key, this.isError = true});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpace.s4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: isError ? colors.danger : colors.inkMuted),
        ),
      ),
    );
  }
}

/// Full-width primary button that shows progress while [busy], keeping its label for screen
/// readers.
class BusyFilledButton extends StatelessWidget {
  const BusyFilledButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? Semantics(
              label: label,
              child: const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Text(label),
    );
  }
}
