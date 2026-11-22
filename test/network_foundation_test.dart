import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';

/// In-memory fake of FlutterSecureStorage for deterministic testing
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

/// Mock HTTP Adapter for end-to-end testing of ApiClient and Interceptors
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
  group('ApiConfig Tests', () {
    test('validateAndNormalizeUrl validates valid HTTP and HTTPS URLs', () {
      expect(
        ApiConfig.validateAndNormalizeUrl('http://10.0.2.2:8000'),
        equals('http://10.0.2.2:8000'),
      );
      expect(
        ApiConfig.validateAndNormalizeUrl('http://10.0.2.2:8000/'),
        equals('http://10.0.2.2:8000'),
      );
      expect(
        ApiConfig.validateAndNormalizeUrl('https://api.mediassist.org/'),
        equals('https://api.mediassist.org'),
      );
      expect(
        ApiConfig.validateAndNormalizeUrl('  http://192.168.1.150:8000  '),
        equals('http://192.168.1.150:8000'),
      );
    });

    test('validateAndNormalizeUrl throws FormatException on invalid inputs', () {
      expect(() => ApiConfig.validateAndNormalizeUrl(''), throwsFormatException);
      expect(() => ApiConfig.validateAndNormalizeUrl('   '), throwsFormatException);
      expect(() => ApiConfig.validateAndNormalizeUrl('ftp://example.com'), throwsFormatException);
      expect(() => ApiConfig.validateAndNormalizeUrl('not-a-url'), throwsFormatException);
      expect(() => ApiConfig.validateAndNormalizeUrl('http://'), throwsFormatException);
    });

    test('resolveBaseUrl prioritizes explicit override', () {
      final url = ApiConfig.resolveBaseUrl(
        explicitOverride: 'http://192.168.0.50:8000',
        isWebOverride: true,
      );
      expect(url, equals('http://192.168.0.50:8000'));
    });

    test('resolveBaseUrl selects web default when web platform is detected', () {
      final url = ApiConfig.resolveBaseUrl(
        isWebOverride: true,
        isAndroidOverride: false,
      );
      expect(url, equals(ApiConfig.defaultWebUrl));
    });

    test('resolveBaseUrl selects emulator default when android platform is detected', () {
      final url = ApiConfig.resolveBaseUrl(
        isWebOverride: false,
        isAndroidOverride: true,
      );
      expect(url, equals(ApiConfig.defaultEmulatorUrl));
    });

    test('resolveBaseUrl selects localhost default for desktop/iOS simulator', () {
      final url = ApiConfig.resolveBaseUrl(
        isWebOverride: false,
        isAndroidOverride: false,
      );
      expect(url, equals(ApiConfig.defaultLocalhostUrl));
    });
  });

  group('ApiException Tests', () {
    test('decodes standard backend JSON error envelope', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/api/v1/auth/login'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/auth/login'),
          statusCode: 400,
          headers: Headers.fromMap({
            'x-request-id': ['req-xyz-12345'],
          }),
          data: {
            'code': 'INVALID_CREDENTIALS',
            'message': 'Invalid phone or PIN entered.',
            'status': 400,
            'details': {'attempts_remaining': 2},
          },
        ),
        type: DioExceptionType.badResponse,
      );

      final apiException = ApiException.fromDioException(dioException);

      expect(apiException.statusCode, equals(400));
      expect(apiException.errorCode, equals('INVALID_CREDENTIALS'));
      expect(apiException.message, equals('Invalid phone or PIN entered.'));
      expect(apiException.details, equals({'attempts_remaining': 2}));
      expect(apiException.requestId, equals('req-xyz-12345'));
      expect(apiException.isUnauthorized, isFalse);
    });

    test('properly categorizes authentication and authorization codes', () {
      final unauthorizedException = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 401,
          data: {'code': 'TOKEN_EXPIRED', 'message': 'Token expired'},
        ),
      ));
      expect(unauthorizedException.isUnauthorized, isTrue);

      final forbiddenException = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 403,
          data: {'code': 'SHARE_REVOKED', 'message': 'Access was revoked'},
        ),
      ));
      expect(forbiddenException.isForbidden, isTrue);
    });

    test('categorizes conflict, not found, and server error codes', () {
      final notFoundException = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 404,
          data: {'code': 'SESSION_NOT_FOUND', 'message': 'Not found'},
        ),
      ));
      expect(notFoundException.isNotFound, isTrue);

      final conflictException = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 409,
          data: {'code': 'PHONE_ALREADY_REGISTERED', 'message': 'Phone already registered'},
        ),
      ));
      expect(conflictException.isConflict, isTrue);

      final serverException = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 500,
          data: {'code': 'DATABASE_ERROR', 'message': 'Internal failure'},
        ),
      ));
      expect(serverException.isServerError, isTrue);
    });

    test('maps connection and timeout DioException types gracefully', () {
      final connTimeout = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionTimeout,
      ));
      expect(connTimeout.errorCode, equals('CONNECTION_TIMEOUT'));
      expect(connTimeout.isNetworkError, isTrue);

      final connError = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionError,
      ));
      expect(connError.errorCode, equals('CONNECTION_ERROR'));
      expect(connError.isNetworkError, isTrue);

      final cancelError = ApiException.fromDioException(DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.cancel,
      ));
      expect(cancelError.errorCode, equals('REQUEST_CANCELLED'));
    });
  });

  group('TokenStorageService Tests', () {
    late FakeFlutterSecureStorage fakeStorage;
    late TokenStorageService tokenService;

    setUp(() {
      fakeStorage = FakeFlutterSecureStorage();
      tokenService = TokenStorageService(storage: fakeStorage);
    });

    test('saves, reads, and updates access token', () async {
      expect(await tokenService.getAccessToken(), isNull);

      await tokenService.saveAccessToken('jwt.mock.access.token');
      expect(await tokenService.getAccessToken(), equals('jwt.mock.access.token'));

      await tokenService.saveAccessToken('jwt.mock.updated.token');
      expect(await tokenService.getAccessToken(), equals('jwt.mock.updated.token'));
    });

    test('saves, reads, and updates refresh token', () async {
      expect(await tokenService.getRefreshToken(), isNull);

      await tokenService.saveRefreshToken('jwt.mock.refresh.token');
      expect(await tokenService.getRefreshToken(), equals('jwt.mock.refresh.token'));
    });

    test('clearSession removes both access and refresh tokens', () async {
      await tokenService.saveAccessToken('access123');
      await tokenService.saveRefreshToken('refresh123');

      expect(await tokenService.getAccessToken(), equals('access123'));
      expect(await tokenService.getRefreshToken(), equals('refresh123'));

      await tokenService.clearSession();

      expect(await tokenService.getAccessToken(), isNull);
      expect(await tokenService.getRefreshToken(), isNull);
    });
  });

  group('ApiClient and Interceptors Integration Tests', () {
    test('attaches Authorization header when token is present', () async {
      final fakeStorage = FakeFlutterSecureStorage();
      final tokenService = TokenStorageService(storage: fakeStorage);
      await tokenService.saveAccessToken('test-jwt-token-value');

      late RequestOptions capturedOptions;

      final adapter = MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({'success': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: tokenService,
        httpClientAdapter: adapter,
      );

      final response = await client.get<Map<String, dynamic>>('/api/v1/health');

      expect(response.statusCode, equals(200));
      expect(capturedOptions.headers['Authorization'], equals('Bearer test-jwt-token-value'));
      expect(capturedOptions.headers.containsKey('X-Request-ID'), isTrue);
      expect(capturedOptions.headers['X-Request-ID'].toString().startsWith('req-'), isTrue);
    });

    test('does not attach Authorization header when token is absent', () async {
      final fakeStorage = FakeFlutterSecureStorage();
      final tokenService = TokenStorageService(storage: fakeStorage);

      late RequestOptions capturedOptions;

      final adapter = MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({'status': 'ok'}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: tokenService,
        httpClientAdapter: adapter,
      );

      await client.get<Map<String, dynamic>>('/api/v1/public');

      expect(capturedOptions.headers.containsKey('Authorization'), isFalse);
      expect(capturedOptions.headers.containsKey('X-Request-ID'), isTrue);
    });

    test('preserves caller-supplied X-Request-ID header', () async {
      late RequestOptions capturedOptions;

      final adapter = MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({'status': 'ok'}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        httpClientAdapter: adapter,
      );

      await client.get<Map<String, dynamic>>(
        '/api/v1/custom-request',
        options: Options(headers: {'X-Request-ID': 'custom-id-999'}),
      );

      expect(capturedOptions.headers['X-Request-ID'], equals('custom-id-999'));
    });

    test('translates 400 badResponse into ApiException in post call', () async {
      final adapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'code': 'INVALID_REQUEST',
            'message': 'Field phone is required.',
            'status': 400,
          }),
          400,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'x-request-id': ['req-failed-001'],
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        httpClientAdapter: adapter,
      );

      expect(
        () async => await client.post<Map<String, dynamic>>('/api/v1/auth/login', data: {}),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.errorCode, 'errorCode', 'INVALID_REQUEST')
            .having((e) => e.message, 'message', 'Field phone is required.')
            .having((e) => e.requestId, 'requestId', 'req-failed-001')),
      );
    });
  });
}
