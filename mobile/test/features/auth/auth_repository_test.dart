import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/core/api/auth_interceptor.dart';
import 'package:home_ledger/core/api/token_refresher.dart';
import 'package:home_ledger/core/db/app_database.dart';
import 'package:home_ledger/features/auth/data/auth_repository.dart';
import 'package:home_ledger/features/auth/data/google_id_token_source.dart';
import 'package:home_ledger/features/auth/data/token_store.dart';
import 'package:home_ledger/features/auth/domain/auth_failure.dart';
import 'package:home_ledger_api/home_ledger_api.dart' as api;

import '../../core/db/test_database.dart';
import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart' show signedInTokens;

class FakeGoogle implements GoogleIdTokenSource {
  FakeGoogle(this.token);
  final String? token;
  int signOuts = 0;

  @override
  Future<String?> signIn() async => token;

  @override
  Future<void> signOut() async => signOuts++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late FakeApi fake;
  late TokenStore tokens;

  AuthRepository repo({GoogleIdTokenSource? google}) {
    final public = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = fake;
    final secured = Dio(BaseOptions(baseUrl: 'http://api'))..httpClientAdapter = fake;
    secured.interceptors.add(
      AuthInterceptor(
        store: tokens,
        refresher: TokenRefresher(
          store: tokens,
          api: api.AuthApi(public),
          onSessionEnded: () async {},
        ),
        dio: () => secured,
      ),
    );
    return AuthRepository(
      publicApi: api.AuthApi(public),
      securedApi: api.AuthApi(secured),
      tokens: tokens,
      settings: db.settingsDao,
      profiles: db.profilesDao,
      device: () async => api.Device(
        deviceId: await db.settingsDao.installId(),
        platform: api.DevicePlatformEnum.android,
        appVersion: '0.1.0',
      ),
      google: google,
    );
  }

  setUp(() {
    db = openTestDatabase();
    fake = FakeApi();
    FlutterSecureStorage.setMockInitialValues({});
    tokens = TokenStore(const FlutterSecureStorage());
  });
  tearDown(() => db.close());

  group('requestCode', () {
    test('sends the trimmed email', () async {
      fake.on('POST /v1/auth/otp/request', (_) => const FakeResponse(202, {'status': 'accepted'}));
      await repo().requestCode('  ayesha@example.com ');
      expect(fake.requests.single.json, {'email': 'ayesha@example.com'});
    });

    final cases = {
      'rate limited (429)': (const FakeResponse(429, null), AuthFailure.tooManyRequests),
      'email could not be sent': (
        FakeResponse(503, ApiFixtures.error('email_unavailable')),
        AuthFailure.emailUnavailable,
      ),
      'bad email': (
        FakeResponse(400, ApiFixtures.error('validation_failed')),
        AuthFailure.invalidEmail,
      ),
      'unexpected server error': (
        FakeResponse(500, ApiFixtures.error('internal_error')),
        AuthFailure.unknown,
      ),
    };
    cases.forEach((name, c) {
      test('maps $name to ${c.$2.name}', () async {
        fake.on('POST /v1/auth/otp/request', (_) => c.$1);
        await expectLater(
          repo().requestCode('a@b.co'),
          throwsA(isA<AuthException>().having((e) => e.failure, 'failure', c.$2)),
        );
      });
    });

    test('maps no connection to network', () async {
      fake.offline = true;
      await expectLater(
        repo().requestCode('a@b.co'),
        throwsA(isA<AuthException>().having((e) => e.failure, 'failure', AuthFailure.network)),
      );
    });
  });

  group('verifyCode', () {
    test('signs in: stores tokens, the profile, and the current profile', () async {
      await db.settingsDao.setLocale('ur');
      fake.on('POST /v1/auth/otp/verify', (_) => FakeResponse(200, ApiFixtures.authResponse()));

      await repo().verifyCode('ayesha@example.com', '123456');

      final body = fake.requests.single.json!;
      expect(body['email'], 'ayesha@example.com');
      expect(body['code'], '123456');
      expect(body['locale'], 'ur', reason: 'the language picked on this phone');
      expect(body['device'], {
        'deviceId': await db.settingsDao.installId(),
        'platform': 'android',
        'appVersion': '0.1.0',
      });

      expect((await tokens.read())!.accessToken, 'access-1');
      final settings = await db.settingsDao.get();
      expect(settings.currentProfileId, ApiFixtures.profileId);
      final profile = await db.profilesDao.findById(ApiFixtures.profileId);
      expect(profile!.displayName, 'Ayesha');
      expect(profile.userId, ApiFixtures.userId);
      expect(profile.currency, 'PKR');
    });

    test('omits locale if none was chosen', () async {
      fake.on('POST /v1/auth/otp/verify', (_) => FakeResponse(200, ApiFixtures.authResponse()));
      await repo().verifyCode('a@b.co', '123456');
      expect(fake.requests.single.json!['locale'], isNull);
    });

    for (final (code, failure) in [
      ('invalid_code', AuthFailure.invalidCode),
      ('account_locked', AuthFailure.accountLocked),
    ]) {
      test('$code → ${failure.name}, and nothing is stored', () async {
        fake.on('POST /v1/auth/otp/verify', (_) => FakeResponse(401, ApiFixtures.error(code)));
        await expectLater(
          repo().verifyCode('a@b.co', '000000'),
          throwsA(isA<AuthException>().having((e) => e.failure, 'failure', failure)),
        );
        expect(await tokens.read(), isNull);
        expect((await db.settingsDao.get()).currentProfileId, isNull);
      });
    }
  });

  group('Google', () {
    test('signs in with the ID token from Google', () async {
      fake.on('POST /v1/auth/google', (r) {
        expect(r.json!['idToken'], 'google-id-token');
        return FakeResponse(200, ApiFixtures.authResponse());
      });
      expect(await repo(google: FakeGoogle('google-id-token')).signInWithGoogle(), isTrue);
      expect((await db.settingsDao.get()).currentProfileId, ApiFixtures.profileId);
    });

    test('closing the Google sheet is not an error and calls nothing', () async {
      expect(await repo(google: FakeGoogle(null)).signInWithGoogle(), isFalse);
      expect(fake.requests, isEmpty);
    });

    test('server rejects the Google token → google failure', () async {
      fake.on(
        'POST /v1/auth/google',
        (_) => FakeResponse(401, ApiFixtures.error('invalid_google_token')),
      );
      await expectLater(
        repo(google: FakeGoogle('t')).signInWithGoogle(),
        throwsA(isA<AuthException>().having((e) => e.failure, 'failure', AuthFailure.google)),
      );
    });
  });

  group('signOut', () {
    Future<void> signIn() async {
      FlutterSecureStorage.setMockInitialValues(signedInTokens());
      tokens = TokenStore(const FlutterSecureStorage());
      await db.settingsDao.setCurrentProfile(ApiFixtures.profileId);
    }

    test('revokes the session on the server with the access token, then clears locally', () async {
      await signIn();
      fake.on('POST /v1/auth/logout', (_) => const FakeResponse(204));
      final google = FakeGoogle('t');

      await repo(google: google).signOut();

      expect(fake.sent('POST /v1/auth/logout').single.authorization, 'Bearer access-0');
      expect(await tokens.read(), isNull);
      expect((await db.settingsDao.get()).currentProfileId, isNull);
      expect(google.signOuts, 1);
    });

    test('offline still signs out on this phone', () async {
      await signIn();
      fake.offline = true;

      await repo().signOut();

      expect(await tokens.read(), isNull);
      expect((await db.settingsDao.get()).currentProfileId, isNull);
    });
  });
}
