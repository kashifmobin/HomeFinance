import 'package:dio/dio.dart';

import '../../features/auth/data/token_store.dart';
import '../../features/auth/domain/auth_tokens.dart';
import 'token_refresher.dart';

/// Adds `Authorization: Bearer` to the endpoints the contract marks secure, refreshing the access
/// token first when it is about to expire, and retries once after a 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStore store,
    required TokenRefresher refresher,
    required Dio Function() dio,
    DateTime Function()? clock,
  }) : _store = store,
       _refresher = refresher,
       _dio = dio,
       _clock = clock ?? DateTime.now;

  final TokenStore _store;
  final TokenRefresher _refresher;
  final Dio Function() _dio;
  final DateTime Function() _clock;

  static const _retried = 'auth_retried';

  /// The generated client lists each operation's security schemes in `extra['secure']`.
  static bool _isSecure(RequestOptions o) {
    final secure = o.extra['secure'];
    return secure is List && secure.isNotEmpty;
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isSecure(options)) return handler.next(options);
    try {
      var tokens = await _store.read();
      if (tokens == null || tokens.accessExpiresSoon(_clock())) {
        tokens = await _refresher.refresh();
      }
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      handler.next(options);
    } on SessionEndedException catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    } on DioException catch (e) {
      handler.reject(e);
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || !_isSecure(options) || options.extra[_retried] == true) {
      return handler.next(err);
    }
    final sent = (options.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
    try {
      await _refresher.refresh(rejectedAccessToken: sent);
      // A copy, marked so a second 401 isn't retried again; onRequest attaches the new token.
      final retry = options.copyWith(
        headers: {...options.headers}..remove('Authorization'),
        extra: {...options.extra, _retried: true},
      );
      handler.resolve(await _dio().fetch<dynamic>(retry));
    } on SessionEndedException catch (e) {
      handler.next(DioException(requestOptions: options, response: err.response, error: e));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
