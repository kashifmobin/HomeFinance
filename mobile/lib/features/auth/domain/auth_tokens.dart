import 'package:meta/meta.dart';

/// The signed-in session's tokens. Kept only in secure storage, never in SQLite or logs.
@immutable
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.refreshToken,
    required this.refreshTokenExpiresAt,
  });

  final String accessToken;
  final DateTime accessTokenExpiresAt;

  /// Single use: each refresh returns a new one and the old one stops working.
  final String refreshToken;
  final DateTime refreshTokenExpiresAt;

  /// True when the access token has expired or will within [margin] (clock skew, slow networks).
  bool accessExpiresSoon(DateTime now, {Duration margin = const Duration(seconds: 30)}) =>
      !now.add(margin).isBefore(accessTokenExpiresAt);

  @override
  String toString() => 'AuthTokens(<redacted>)'; // never print token values
}

/// The session is over (signed out, or the server rejected the refresh token). Sign in again.
class SessionEndedException implements Exception {
  const SessionEndedException();

  @override
  String toString() => 'SessionEndedException';
}
