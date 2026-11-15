import 'package:google_sign_in/google_sign_in.dart';

/// Gets a Google ID token for `POST /v1/auth/google`. Behind an interface so tests don't touch
/// the platform plugin.
abstract interface class GoogleIdTokenSource {
  /// Returns the ID token, or null if the person closed the Google sheet.
  Future<String?> signIn();

  /// Forget the chosen Google account, so the next sign-in asks again.
  Future<void> signOut();
}

/// The `google_sign_in` plugin (Android and iOS).
class PluginGoogleIdTokenSource implements GoogleIdTokenSource {
  PluginGoogleIdTokenSource(this._serverClientId);

  final String _serverClientId;
  Future<void>? _init;

  Future<void> _ready() =>
      _init ??= GoogleSignIn.instance.initialize(serverClientId: _serverClientId);

  @override
  Future<String?> signIn() async {
    await _ready();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _ready();
    await GoogleSignIn.instance.signOut();
  }
}
