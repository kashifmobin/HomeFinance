import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A canned answer from [FakeApi].
class FakeResponse {
  const FakeResponse(this.status, [this.body]);
  final int status;
  final Object? body;
}

typedef FakeHandler = FutureOr<FakeResponse> Function(FakeRequest request);

/// What the app sent.
class FakeRequest {
  FakeRequest(this.options) : authorization = options.headers['Authorization'] as String?;
  final RequestOptions options;

  String get method => options.method;
  String get path => options.path;

  /// As sent (captured now, since Dio may reuse the options object).
  final String? authorization;

  Map<String, dynamic>? get json => switch (options.data) {
    final String s when s.isNotEmpty => jsonDecode(s) as Map<String, dynamic>,
    final Map<String, dynamic> m => m,
    _ => null,
  };
}

/// Fake HTTP transport for Dio: route `'POST /v1/auth/otp/verify'` → handler. Unrouted requests
/// (and everything when [offline]) fail like a missing connection. No real network in tests.
class FakeApi implements HttpClientAdapter {
  final _routes = <String, FakeHandler>{};
  final requests = <FakeRequest>[];
  bool offline = false;

  void on(String route, FakeHandler handler) => _routes[route] = handler;

  List<FakeRequest> sent(String route) =>
      requests.where((r) => '${r.method} ${r.path}' == route).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final request = FakeRequest(options);
    requests.add(request);
    final handler = _routes['${options.method} ${options.path}'];
    if (offline || handler == null) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline (FakeApi)');
    }
    final r = await handler(request);
    return ResponseBody.fromString(
      r.body == null ? '' : jsonEncode(r.body),
      r.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Response bodies shaped like shared/openapi.yaml.
abstract final class ApiFixtures {
  static const profileId = '0b7f1d1e-5b1a-4c4e-9a59-1d2a3b4c5d6e';
  static const userId = '9a1b2c3d-4e5f-4a6b-8c7d-0e1f2a3b4c5d';

  static Map<String, dynamic> tokenPair({
    String access = 'access-1',
    String refresh = 'refresh-1',
    DateTime? accessExpiresAt,
  }) => {
    'accessToken': access,
    'accessTokenExpiresAt':
        (accessExpiresAt ?? DateTime.now().toUtc().add(const Duration(minutes: 15)))
            .toIso8601String(),
    'refreshToken': refresh,
    'refreshTokenExpiresAt': DateTime.now().toUtc().add(const Duration(days: 30)).toIso8601String(),
  };

  static Map<String, dynamic> me({String name = 'Ayesha', String locale = 'en'}) => {
    'user': {
      'id': userId,
      'email': 'ayesha@example.com',
      'emailVerified': true,
      'hasGoogle': false,
    },
    'profile': {
      'id': profileId,
      'kind': 'user',
      'displayName': name,
      'avatar': null,
      'birthDate': null,
      'currency': 'PKR',
      'locale': locale,
      'updatedAt': '2026-11-15T10:00:00.000Z',
    },
  };

  static Map<String, dynamic> authResponse({bool isNewUser = true}) => {
    ...tokenPair(),
    'isNewUser': isNewUser,
    'me': me(),
  };

  static Map<String, dynamic> error(String code) => {
    'error': {'code': code, 'message': code},
  };
}
