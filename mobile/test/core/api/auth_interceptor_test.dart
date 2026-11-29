import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/api/auth_interceptor.dart';
import 'package:home_ledger/core/api/token_refresher.dart';
import 'package:home_ledger/features/auth/data/token_store.dart';
import 'package:home_ledger/features/auth/domain/auth_tokens.dart';
import 'package:home_ledger_api/home_ledger_api.dart';

import '../../helpers/fake_api.dart';

/// Wires the refresher and interceptor the same way api_providers.dart does, on a [FakeApi].
class Harness {
  Harness({Map<String, String>? secure}) {
    FlutterSecureStorage.setMockInitialValues(secure ?? {});
    store = TokenStore(const FlutterSecureStorage());
    final public = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = api;
    refresher = TokenRefresher(
      store: store,
      api: AuthApi(public),
      onSessionEnded: () async => sessionEnded++,
    );
    dio = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = api;
    dio.interceptors.add(
      AuthInterceptor(store: store, refresher: refresher, dio: () => dio, clock: () => now),
    );
    me = MeApi(dio);
  }

  final api = FakeApi();
  late final TokenStore store;
  late final TokenRefresher refresher;
  late final Dio dio;
  late final MeApi me;
  int sessionEnded = 0;
  DateTime now = DateTime.utc(2026, 11, 15, 12);

  int get refreshCalls => api.sent('POST /v1/auth/refresh').length;
}

Map<String, String> tokens({
  String access = 'access-0',
  String refresh = 'refresh-0',
  required DateTime accessExpiresAt,
}) => {
  'auth.access_token': access,
  'auth.access_expires_at': accessExpiresAt.toIso8601String(),
  'auth.refresh_token': refresh,
  'auth.refresh_expires_at': accessExpiresAt.add(const Duration(days: 30)).toIso8601String(),
};

final _validUntil = DateTime.utc(2026, 11, 15, 12, 10); // 10 min after Harness.now
final _expired = DateTime.utc(2026, 11, 15, 11, 59);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('public endpoints get no Authorization header', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    h.api.on('POST /v1/auth/otp/request', (_) => const FakeResponse(202, {'status': 'accepted'}));
    await AuthApi(h.dio).requestOtp(otpRequest: OtpRequest(email: 'a@b.co'));
    expect(h.api.requests.single.authorization, isNull);
  });

  test('secure endpoints get the stored access token', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    h.api.on('GET /v1/me', (_) => FakeResponse(200, ApiFixtures.me()));
    final res = await h.me.getMe();
    expect(res.data!.profile.displayName, 'Ayesha');
    expect(h.api.requests.single.authorization, 'Bearer access-0');
    expect(h.refreshCalls, 0);
  });

  test('an access token about to expire is refreshed before the call', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _expired));
    h.api.on('POST /v1/auth/refresh', (r) {
      expect(r.json, {'refreshToken': 'refresh-0'});
      return FakeResponse(200, ApiFixtures.tokenPair(access: 'access-1', refresh: 'refresh-1'));
    });
    h.api.on('GET /v1/me', (_) => FakeResponse(200, ApiFixtures.me()));

    await h.me.getMe();

    expect(h.refreshCalls, 1);
    expect(h.api.sent('GET /v1/me').single.authorization, 'Bearer access-1');
    expect((await h.store.read())!.refreshToken, 'refresh-1');
  });

  test('a 401 refreshes once and retries the call with the new token', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    h.api.on('POST /v1/auth/refresh', (_) => FakeResponse(200, ApiFixtures.tokenPair()));
    h.api.on(
      'GET /v1/me',
      (r) => r.authorization == 'Bearer access-1'
          ? FakeResponse(200, ApiFixtures.me())
          : FakeResponse(401, ApiFixtures.error('invalid_token')),
    );

    final res = await h.me.getMe();

    expect(res.statusCode, 200);
    expect(h.refreshCalls, 1);
    expect(h.api.sent('GET /v1/me').map((r) => r.authorization), [
      'Bearer access-0',
      'Bearer access-1',
    ]);
  });

  test('parallel calls that all get 401 share ONE refresh (no refresh-token reuse)', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    final release = Completer<void>();
    h.api.on('POST /v1/auth/refresh', (_) async {
      await release.future; // hold the refresh open while the other calls fail
      return FakeResponse(200, ApiFixtures.tokenPair());
    });
    h.api.on(
      'GET /v1/me',
      (r) => r.authorization == 'Bearer access-1'
          ? FakeResponse(200, ApiFixtures.me())
          : FakeResponse(401, ApiFixtures.error('invalid_token')),
    );

    final calls = List.generate(3, (_) => h.me.getMe());
    await Future<void>.delayed(Duration.zero);
    release.complete();
    final results = await Future.wait(calls);

    expect(results.map((r) => r.statusCode), [200, 200, 200]);
    expect(h.refreshCalls, 1);
  });

  test('parallel calls with an expired token also share one refresh', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _expired));
    h.api.on('POST /v1/auth/refresh', (_) => FakeResponse(200, ApiFixtures.tokenPair()));
    h.api.on('GET /v1/me', (_) => FakeResponse(200, ApiFixtures.me()));

    await Future.wait(List.generate(4, (_) => h.me.getMe()));

    expect(h.refreshCalls, 1);
  });

  test('a rejected refresh token ends the session and clears the tokens', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _expired));
    h.api.on(
      'POST /v1/auth/refresh',
      (_) => FakeResponse(401, ApiFixtures.error('invalid_refresh_token')),
    );

    await expectLater(
      h.me.getMe(),
      throwsA(isA<DioException>().having((e) => e.error, 'error', isA<SessionEndedException>())),
    );
    expect(h.sessionEnded, 1);
    expect(await h.store.read(), isNull);
    expect(h.api.sent('GET /v1/me'), isEmpty);
  });

  test('offline during refresh keeps the tokens (sign-in is not lost)', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _expired));
    h.api.offline = true;

    await expectLater(h.me.getMe(), throwsA(isA<DioException>()));

    expect(h.sessionEnded, 0);
    expect((await h.store.read())!.refreshToken, 'refresh-0');
  });

  test('no stored session: secure calls fail without a network call', () async {
    final h = Harness();
    await expectLater(h.me.getMe(), throwsA(isA<DioException>()));
    expect(h.api.requests, isEmpty);
    expect(h.sessionEnded, 1);
  });

  test('a 401 on the retry is not retried again', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    h.api.on('POST /v1/auth/refresh', (_) => FakeResponse(200, ApiFixtures.tokenPair()));
    h.api.on('GET /v1/me', (_) => FakeResponse(401, ApiFixtures.error('session_revoked')));

    await expectLater(h.me.getMe(), throwsA(isA<DioException>()));
    expect(h.api.sent('GET /v1/me'), hasLength(2));
    expect(h.refreshCalls, 1);
  });

  test('tokens never appear in toString (logs, crash reports)', () async {
    final h = Harness(secure: tokens(accessExpiresAt: _validUntil));
    final t = (await h.store.read())!;
    expect(t.toString(), isNot(contains('access-0')));
    expect(t.toString(), isNot(contains('refresh-0')));
  });
}
