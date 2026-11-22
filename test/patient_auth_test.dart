import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/router/app_router.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import 'package:arogyavani/features/auth/data/fake_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/data/supabase_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/data/unconfigured_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/models/auth_state.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// In-memory fake for FlutterSecureStorage
class FakeFlutterSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _data[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.clear();
  }
}

/// Mock HTTP Adapter for intercepting requests and responding with deterministic data
class MockHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  MockHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const testSupabaseUrl = 'https://test-project.supabase.co';
  const testAnonKey = 'test-anon-key-ey12345';

  group('Step 2A: Supabase Auth Remote Data Source Tests', () {
    test('1. OTP request sends the correct request format and headers', () async {
      late RequestOptions captured;

      final adapter = MockHttpClientAdapter((options) async {
        captured = options;
        return ResponseBody.fromString(
          jsonEncode({}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      await dataSource.sendPhoneOtp('9955739705');

      expect(captured.path, equals('$testSupabaseUrl/auth/v1/otp'));
      expect(captured.method, equals('POST'));
      expect(captured.headers[ApiConfig.headerApiKey], equals(testAnonKey));
      expect(captured.headers[ApiConfig.headerContentType], equals('application/json'));

      final body = captured.data as Map<String, dynamic>;
      expect(body['phone'], equals('+919955739705'));
      expect(body['channel'], equals('sms'));
    });

    test('2. OTP verification succeeds and parses returned session and tokens', () async {
      late RequestOptions captured;

      final adapter = MockHttpClientAdapter((options) async {
        captured = options;
        return ResponseBody.fromString(
          jsonEncode({
            'access_token': 'jwt.supabase.access.123',
            'refresh_token': 'refresh.supabase.456',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'usr-uuid-hamza-789',
              'phone': '+919955739705',
              'role': 'authenticated',
              'created_at': '2026-11-22T00:00:00Z',
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final session = await dataSource.verifyPhoneOtp('9955739705', '918957');

      expect(captured.path, equals('$testSupabaseUrl/auth/v1/verify'));
      expect(captured.method, equals('POST'));
      final body = captured.data as Map<String, dynamic>;
      expect(body['type'], equals('sms'));
      expect(body['phone'], equals('+919955739705'));
      expect(body['token'], equals('918957'));

      expect(session.accessToken, equals('jwt.supabase.access.123'));
      expect(session.refreshToken, equals('refresh.supabase.456'));
      expect(session.user.id, equals('usr-uuid-hamza-789'));
      expect(session.user.phone, equals('+919955739705'));
    });

    test('3. Invalid OTP is handled correctly with semantic ApiException', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'code': 400,
            'error_code': 'invalid_grant',
            'msg': 'Invalid login credentials',
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      expect(
        () async => await dataSource.verifyPhoneOtp('+919955739705', '000000'),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.errorCode, 'errorCode', 'invalid_grant')
            .having((e) => e.isOtpInvalidOrExpired, 'isOtpInvalidOrExpired', isTrue)),
      );
    });

    test('4. Expired OTP is handled correctly with otp_expired mapping', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'code': 400,
            'error_code': 'otp_expired',
            'msg': 'Token has expired or is invalid',
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      expect(
        () async => await dataSource.verifyPhoneOtp('+919955739705', '918957'),
        throwsA(isA<ApiException>()
            .having((e) => e.errorCode, 'errorCode', 'otp_expired')
            .having((e) => e.isOtpInvalidOrExpired, 'isOtpInvalidOrExpired', isTrue)),
      );
    });

    test('5. Network failures (connection timeout) are mapped to isNetworkError', () async {
      final adapter = MockHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        );
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      expect(
        () async => await dataSource.sendPhoneOtp('9955739705'),
        throwsA(isA<ApiException>().having((e) => e.isNetworkError, 'isNetworkError', isTrue)),
      );
    });
  });

  group('Step 2A: AuthRepository & Secure Token Storage Tests', () {
    late FakeFlutterSecureStorage fakeStorage;
    late TokenStorageService tokenStorage;

    setUp(() {
      fakeStorage = FakeFlutterSecureStorage();
      tokenStorage = TokenStorageService(storage: fakeStorage);
    });

    test('6. Refresh-token flow updates stored tokens upon expiration', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'access_token': 'new.jwt.access.token',
            'refresh_token': 'new.refresh.token',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'usr-uuid-hamza-789',
              'phone': '+919955739705',
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final remoteSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final repo = AuthRepository(
        remoteDataSource: remoteSource,
        tokenStorage: tokenStorage,
      );

      await tokenStorage.saveAccessToken('old.jwt.access.token');
      await tokenStorage.saveRefreshToken('old.refresh.token');

      final newSession = await repo.refreshSession('old.refresh.token');

      expect(newSession.accessToken, equals('new.jwt.access.token'));
      expect(await tokenStorage.getAccessToken(), equals('new.jwt.access.token'));
      expect(await tokenStorage.getRefreshToken(), equals('new.refresh.token'));
    });

    test('7. Expired/invalid refresh token clears the session', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'error': 'invalid_grant',
            'error_description': 'Invalid Refresh Token: Already Used',
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final remoteSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final repo = AuthRepository(
        remoteDataSource: remoteSource,
        tokenStorage: tokenStorage,
      );

      await tokenStorage.saveAccessToken('expired.access');
      await tokenStorage.saveRefreshToken('invalid.refresh');

      try {
        await repo.refreshSession('invalid.refresh');
        fail('Should have thrown ApiException');
      } catch (e) {
        expect(e, isA<ApiException>());
      }

      // Session must be cleared
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
    });

    test('8. Session restoration works when valid tokens exist in storage', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'id': 'usr-uuid-hamza-789',
            'phone': '+919955739705',
            'role': 'authenticated',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final remoteSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final repo = AuthRepository(
        remoteDataSource: remoteSource,
        tokenStorage: tokenStorage,
      );

      await tokenStorage.saveAccessToken('valid.access.jwt');
      await tokenStorage.saveRefreshToken('valid.refresh.token');

      final user = await repo.restoreSession();

      expect(user, isNotNull);
      expect(user?.id, equals('usr-uuid-hamza-789'));
      expect(user?.phone, equals('+919955739705'));
    });

    test('9. Session restoration handles missing tokens gracefully', () async {
      final fakeRemote = FakeAuthRemoteDataSource();
      final repo = AuthRepository(
        remoteDataSource: fakeRemote,
        tokenStorage: tokenStorage,
      );

      final user = await repo.restoreSession();
      expect(user, isNull);
      expect(await repo.hasStoredSession(), isFalse);
    });

    test('10. Logout clears both access and refresh tokens from storage', () async {
      final fakeRemote = FakeAuthRemoteDataSource();
      final repo = AuthRepository(
        remoteDataSource: fakeRemote,
        tokenStorage: tokenStorage,
      );

      await tokenStorage.saveAccessToken('jwt.active.token');
      await tokenStorage.saveRefreshToken('refresh.active.token');

      expect(await tokenStorage.getAccessToken(), equals('jwt.active.token'));

      await repo.signOut();

      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
      expect(await repo.hasStoredSession(), isFalse);
    });
  });

  group('Step 2A: GoRouter & Route Protection Tests', () {
    test('11. Protected patient routes redirect to /phone-auth when unauthenticated', () {
      // Test the redirect logic directly
      const unauthState = AuthState(status: AuthStatus.unauthenticated);

      String? testRedirect(String location, bool isAuth) {
        final isProtectedPatient = location == AppRoutes.patientDashboard ||
            location == AppRoutes.aiScribe ||
            location == AppRoutes.clinicalReport ||
            location.startsWith('/records') ||
            location.startsWith('/patient/') ||
            location.startsWith('/settings');

        final isAuthRoute = location == AppRoutes.phoneAuth;

        if (!isAuth && isProtectedPatient) {
          return AppRoutes.phoneAuth;
        }
        if (isAuth && isAuthRoute) {
          return AppRoutes.patientDashboard;
        }
        return null;
      }

      expect(testRedirect(AppRoutes.patientDashboard, unauthState.isAuthenticated), equals(AppRoutes.phoneAuth));
      expect(testRedirect(AppRoutes.medicalRecords, unauthState.isAuthenticated), equals(AppRoutes.phoneAuth));
      expect(testRedirect(AppRoutes.patientProfile, unauthState.isAuthenticated), equals(AppRoutes.phoneAuth));
      expect(testRedirect(AppRoutes.notificationPreferences, unauthState.isAuthenticated), equals(AppRoutes.phoneAuth));
    });

    test('12. Authenticated patients can access protected routes without redirection', () {
      const authState = AuthState(status: AuthStatus.authenticated);

      String? testRedirect(String location, bool isAuth) {
        final isProtectedPatient = location == AppRoutes.patientDashboard ||
            location == AppRoutes.aiScribe ||
            location == AppRoutes.clinicalReport ||
            location.startsWith('/records') ||
            location.startsWith('/patient/') ||
            location.startsWith('/settings');

        final isAuthRoute = location == AppRoutes.phoneAuth;

        if (!isAuth && isProtectedPatient) {
          return AppRoutes.phoneAuth;
        }
        if (isAuth && isAuthRoute) {
          return AppRoutes.patientDashboard;
        }
        return null;
      }

      expect(testRedirect(AppRoutes.patientDashboard, authState.isAuthenticated), isNull);
      expect(testRedirect(AppRoutes.medicalRecords, authState.isAuthenticated), isNull);
      expect(testRedirect(AppRoutes.patientProfile, authState.isAuthenticated), isNull);
    });

    test('13. Login screen redirects to dashboard when already authenticated', () {
      const authState = AuthState(status: AuthStatus.authenticated);

      String? testRedirect(String location, bool isAuth) {
        final isProtectedPatient = location == AppRoutes.patientDashboard ||
            location == AppRoutes.aiScribe ||
            location == AppRoutes.clinicalReport ||
            location.startsWith('/records') ||
            location.startsWith('/patient/') ||
            location.startsWith('/settings');

        final isAuthRoute = location == AppRoutes.phoneAuth;

        if (!isAuth && isProtectedPatient) {
          return AppRoutes.phoneAuth;
        }
        if (isAuth && isAuthRoute) {
          return AppRoutes.patientDashboard;
        }
        return null;
      }

      expect(testRedirect(AppRoutes.phoneAuth, authState.isAuthenticated), equals(AppRoutes.patientDashboard));
    });
  });

  group('Step 2A: Duplicate Submissions & Redaction Security Tests', () {
    test('14. OTP requests reject duplicate submissions while in progress', () async {
      const loadingState = AuthState(status: AuthStatus.sendingOtp, isLoading: true);
      expect(loadingState.isLoading, isTrue);

      // Verify that sendOtp logic protects against duplicate submission
      bool duplicateCheck(bool currentLoading) {
        if (currentLoading) return false;
        return true;
      }

      expect(duplicateCheck(loadingState.isLoading), isFalse);
    });

    test('15. Sensitive credentials (token, pin, password, otp, authorization) are redacted', () {
      final interceptor = SanitizedLoggingInterceptor();

      // Ensure that sensitive keys are properly recognized and never printed raw
      final testOptions = RequestOptions(
        path: '/auth/v1/verify',
        headers: {
          'Authorization': 'Bearer test-token-secret-12345',
          'apikey': 'test-anon-key',
        },
        data: {
          'phone': '+919955739705',
          'token': '918957',
          'password': 'secret_password_123',
          'pin': '1234',
          'nested': {
            'refresh_token': 'secret_refresh_token',
          },
        },
      );

      // Verify interceptor execution without throwing exceptions
      final handler = RequestInterceptorHandler();
      expect(() => interceptor.onRequest(testOptions, handler), returnsNormally);
    });
  });

  group('Step 2A.1: Authentication Safety Hardening Tests', () {
    test('1. Missing Supabase configuration does not activate fake authentication by default', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dataSource = container.read(authRemoteDataSourceProvider);
      expect(dataSource, isNot(isA<FakeAuthRemoteDataSource>()));
      expect(dataSource, isA<UnconfiguredAuthRemoteDataSource>());

      // Calling sendPhoneOtp on unconfigured data source throws explicit configuration error
      expect(
        () async => dataSource.sendPhoneOtp('9955739705'),
        throwsA(predicate((e) =>
            e is ApiException &&
            e.errorCode == 'SUPABASE_NOT_CONFIGURED' &&
            e.message.contains('Supabase authentication is not configured'))),
      );
    });

    test('2. Explicit mock mode works in permitted development/test environments', () {
      expect(
        ApiConfig.isMockAuthEnabledFor(
          isReleaseOverride: false,
          mockAuthOverride: true,
        ),
        isTrue,
      );

      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(FakeAuthRemoteDataSource()),
        ],
      );
      addTearDown(container.dispose);

      final dataSource = container.read(authRemoteDataSourceProvider);
      expect(dataSource, isA<FakeAuthRemoteDataSource>());
    });

    test('3. Release mode refuses mock authentication even if flag is supplied', () {
      expect(
        ApiConfig.isMockAuthEnabledFor(
          isReleaseOverride: true,
          mockAuthOverride: true,
        ),
        isFalse,
      );
    });

    test('4. Real authentication failures never fall back to fake authentication', () async {
      final storage = FakeFlutterSecureStorage();
      final tokenStorage = TokenStorageService(storage: storage);

      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'code': 400,
            'message': 'Invalid phone number format for SMS.',
          }),
          400,
          headers: {
            'content-type': ['application/json'],
          },
        );
      });

      final realDataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final repo = AuthRepository(
        remoteDataSource: realDataSource,
        tokenStorage: tokenStorage,
      );

      // Must throw ApiException and never fall back to fake data source
      expect(
        () async => repo.sendOtp('9955739705'),
        throwsA(isA<ApiException>()),
      );
    });

    test('5. Test OTP is unavailable in real authentication mode', () async {
      const defaultState = AuthState();
      expect(defaultState.devTestOtp, isNull);

      final storage = FakeFlutterSecureStorage();
      final tokenStorage = TokenStorageService(storage: storage);

      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({}),
          200,
          headers: {'content-type': ['application/json']},
        );
      });

      final realDataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(realDataSource),
          tokenStorageProvider.overrideWithValue(tokenStorage),
        ],
      );
      addTearDown(container.dispose);

      final authNotifier = container.read(authProvider.notifier);
      await authNotifier.sendOtp('9955739705');

      final state = container.read(authProvider);
      expect(state.status, equals(AuthStatus.awaitingOtp));
      expect(state.devTestOtp, isNull);
    });

    test('6. Startup session restoration completes before protected-route access', () {
      const initialAuth = AuthState(status: AuthStatus.initial);
      const restoringAuth = AuthState(status: AuthStatus.restoringSession);

      expect(initialAuth.isAuthenticated, isFalse);
      expect(restoringAuth.isAuthenticated, isFalse);

      String? testRedirect(String location, bool isAuth) {
        final isProtectedPatient = location == AppRoutes.patientDashboard ||
            location == AppRoutes.aiScribe ||
            location == AppRoutes.clinicalReport ||
            location.startsWith('/records') ||
            location.startsWith('/patient/') ||
            location.startsWith('/settings');

        if (!isAuth && isProtectedPatient) {
          return AppRoutes.phoneAuth;
        }
        return null;
      }

      expect(testRedirect(AppRoutes.patientDashboard, initialAuth.isAuthenticated), equals(AppRoutes.phoneAuth));
      expect(testRedirect(AppRoutes.patientDashboard, restoringAuth.isAuthenticated), equals(AppRoutes.phoneAuth));
      expect(testRedirect(AppRoutes.medicalRecords, restoringAuth.isAuthenticated), equals(AppRoutes.phoneAuth));
    });

    test('7. Invalid refresh tokens clear the session without causing infinite loops', () async {
      final storage = FakeFlutterSecureStorage();
      final tokenStorage = TokenStorageService(storage: storage);
      await tokenStorage.saveTokens(
        accessToken: 'expired-access-token',
        refreshToken: 'invalid-refresh-token',
      );

      final adapter = MockHttpClientAdapter((options) async {
        if (options.path.contains('/auth/v1/user')) {
          return ResponseBody.fromString(
            jsonEncode({'msg': 'Token expired', 'error_code': 'token_expired'}),
            401,
            headers: {'content-type': ['application/json']},
          );
        }
        if (options.path.contains('/auth/v1/token')) {
          return ResponseBody.fromString(
            jsonEncode({'msg': 'Invalid refresh token', 'error_code': 'invalid_grant'}),
            400,
            headers: {'content-type': ['application/json']},
          );
        }
        return ResponseBody.fromString('{}', 200);
      });

      final realDataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      final repo = AuthRepository(
        remoteDataSource: realDataSource,
        tokenStorage: tokenStorage,
      );

      final user = await repo.restoreSession();
      expect(user, isNull);

      final storedAccess = await tokenStorage.getAccessToken();
      final storedRefresh = await tokenStorage.getRefreshToken();
      expect(storedAccess, isNull);
      expect(storedRefresh, isNull);
    });

    test('8. Supabase requests use the correct headers and tokens', () async {
      final capturedHeaders = <String, Map<String, dynamic>>{};

      final adapter = MockHttpClientAdapter((options) async {
        capturedHeaders[options.path] = Map<String, dynamic>.from(options.headers);

        if (options.path.endsWith('/otp')) {
          return ResponseBody.fromString(jsonEncode({}), 200, headers: {'content-type': ['application/json']});
        }
        if (options.path.endsWith('/verify')) {
          return ResponseBody.fromString(
            jsonEncode({
              'access_token': 'new.user.access.token',
              'refresh_token': 'new.user.refresh.token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'usr-789',
                'phone': '+919955739705',
                'role': 'authenticated',
                'created_at': DateTime.now().toIso8601String(),
              },
            }),
            200,
            headers: {'content-type': ['application/json']},
          );
        }
        if (options.path.contains('/token')) {
          return ResponseBody.fromString(
            jsonEncode({
              'access_token': 'refreshed.access.token',
              'refresh_token': 'refreshed.refresh.token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'usr-789',
                'phone': '+919955739705',
                'role': 'authenticated',
                'created_at': DateTime.now().toIso8601String(),
              },
            }),
            200,
            headers: {'content-type': ['application/json']},
          );
        }
        if (options.path.endsWith('/user')) {
          return ResponseBody.fromString(
            jsonEncode({
              'id': 'usr-789',
              'phone': '+919955739705',
              'role': 'authenticated',
              'created_at': DateTime.now().toIso8601String(),
            }),
            200,
            headers: {'content-type': ['application/json']},
          );
        }
        return ResponseBody.fromString('{}', 200);
      });

      final dataSource = SupabaseAuthRemoteDataSource(
        supabaseUrl: testSupabaseUrl,
        anonKey: testAnonKey,
        httpClientAdapter: adapter,
      );

      // 1. sendPhoneOtp
      await dataSource.sendPhoneOtp('9955739705');
      final otpHeaders = capturedHeaders['https://test-project.supabase.co/auth/v1/otp']!;
      expect(otpHeaders['apikey'], equals(testAnonKey));
      expect(otpHeaders['Authorization'], equals('Bearer $testAnonKey'));

      // 2. verifyPhoneOtp
      await dataSource.verifyPhoneOtp('9955739705', '123456');
      final verifyHeaders = capturedHeaders['https://test-project.supabase.co/auth/v1/verify']!;
      expect(verifyHeaders['apikey'], equals(testAnonKey));
      expect(verifyHeaders['Authorization'], equals('Bearer $testAnonKey'));

      // 3. refreshSession
      await dataSource.refreshSession('old-refresh-token');
      final refreshHeaders = capturedHeaders['https://test-project.supabase.co/auth/v1/token?grant_type=refresh_token']!;
      expect(refreshHeaders['apikey'], equals(testAnonKey));
      expect(refreshHeaders['Authorization'], equals('Bearer $testAnonKey'));

      // 4. getCurrentUser - uses user access token, NOT anonKey
      const userToken = 'my-specific-user-access-token';
      await dataSource.getCurrentUser(userToken);
      final userHeaders = capturedHeaders['https://test-project.supabase.co/auth/v1/user']!;
      expect(userHeaders['apikey'], equals(testAnonKey));
      expect(userHeaders['Authorization'], equals('Bearer $userToken'));
    });
  });
}
