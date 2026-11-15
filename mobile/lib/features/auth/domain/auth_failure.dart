/// Why a sign-in step failed. The screens map each one to localized text.
enum AuthFailure {
  /// The server rejected the email address (`validation_failed`).
  invalidEmail,

  /// Code wrong, expired or already used (`invalid_code`).
  invalidCode,

  /// Too many wrong codes; sign-in paused for a while (`account_locked`).
  accountLocked,

  /// Rate limited (HTTP 429).
  tooManyRequests,

  /// The server couldn't send the email right now (`email_unavailable`).
  emailUnavailable,

  /// No answer from the server (offline, server down, timeout).
  network,

  /// Google rejected or the server can't check Google tokens (`invalid_google_token`,
  /// `google_not_configured`), or the Google sheet failed.
  google,

  /// Anything else.
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);
  final AuthFailure failure;

  @override
  String toString() => 'AuthException($failure)';
}
