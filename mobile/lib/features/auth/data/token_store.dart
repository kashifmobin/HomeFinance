import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/auth_tokens.dart';

/// Stores the session tokens in the platform's secure storage (Android Keystore, iOS Keychain).
/// Keeps a copy in memory so each API call doesn't go through the platform channel.
class TokenStore {
  TokenStore(this._storage);

  final FlutterSecureStorage _storage;

  static const _access = 'auth.access_token';
  static const _accessExp = 'auth.access_expires_at';
  static const _refresh = 'auth.refresh_token';
  static const _refreshExp = 'auth.refresh_expires_at';

  AuthTokens? _cache;
  bool _loaded = false;

  Future<AuthTokens?> read() async {
    if (_loaded) return _cache;
    final values = await _storage.readAll();
    final access = values[_access];
    final accessExp = DateTime.tryParse(values[_accessExp] ?? '');
    final refresh = values[_refresh];
    final refreshExp = DateTime.tryParse(values[_refreshExp] ?? '');
    _cache = (access == null || accessExp == null || refresh == null || refreshExp == null)
        ? null
        : AuthTokens(
            accessToken: access,
            accessTokenExpiresAt: accessExp,
            refreshToken: refresh,
            refreshTokenExpiresAt: refreshExp,
          );
    _loaded = true;
    return _cache;
  }

  Future<void> save(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    await _storage.write(key: _access, value: tokens.accessToken);
    await _storage.write(
      key: _accessExp,
      value: tokens.accessTokenExpiresAt.toUtc().toIso8601String(),
    );
    await _storage.write(key: _refresh, value: tokens.refreshToken);
    await _storage.write(
      key: _refreshExp,
      value: tokens.refreshTokenExpiresAt.toUtc().toIso8601String(),
    );
  }

  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    for (final key in const [_access, _accessExp, _refresh, _refreshExp]) {
      await _storage.delete(key: key);
    }
  }
}
