import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage_service.dart';
import 'api_config.dart';
import 'api_exception.dart';

/// Interceptor that attaches the Bearer token to outgoing HTTP requests.
class AuthInterceptor extends Interceptor {
  final AuthTokenProvider? tokenProvider;

  AuthInterceptor({this.tokenProvider});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!options.headers.containsKey(ApiConfig.headerAuthorization)) {
      final token = await tokenProvider?.getAccessToken();
      if (token != null && token.trim().isNotEmpty) {
        options.headers[ApiConfig.headerAuthorization] = 'Bearer ${token.trim()}';
      }
    }
    handler.next(options);
  }
}

/// Interceptor that attaches a correlation ID (`X-Request-ID`) to every outgoing request.
class RequestIdInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (!options.headers.containsKey(ApiConfig.headerRequestId)) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final micro = DateTime.now().microsecondsSinceEpoch % 100000;
      options.headers[ApiConfig.headerRequestId] = 'req-$timestamp-$micro';
    }
    handler.next(options);
  }
}

/// Debug-only logging interceptor that automatically redacts sensitive authentication
/// tokens, passwords, PINs, and OTPs.
class SanitizedLoggingInterceptor extends Interceptor {
  static const Set<String> _sensitiveKeys = {
    'password',
    'token',
    'access_token',
    'refresh_token',
    'pin',
    'qr_token',
    'token_hash',
    'share_token',
    'pin_hash',
    'access_token_hash',
    'otp',
    'secret',
    'authorization',
    'apikey',
    'title',
    'description',
    'category',
    'severity',
    'metadata',
    'full_name',
    'emergency_contact_phone',
    'emergency_contact_name',
    'abha_number',
    'abha_address',
    'phone_number',
    'date_of_birth',
    'issuing_facility_or_doctor',
    'document_date',
    'consultation_id',
    'original_filename',
    'download_url',
    'transcription_text',
    'transcription_confidence',
    'audio_bytes',
    'extracted_data',
    'raw_extraction',
    'chief_complaint',
    'patient_notes',
    'symptoms',
    'past_medical_history',
    'current_medications',
    'known_allergies',
    'previous_surgeries',
    'family_medical_history',
    'relevant_lifestyle',
    'uncertainties_or_contradictions',
    'additional_notes',
    'history_of_present_illness',
    'subjective',
    'objective',
    'assessment',
    'plan',
    'structured_symptoms',
    'suggested_diagnoses',
    'flagged_red_flags',
    'doctor_amendments',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
      if (sanitizedHeaders.containsKey(ApiConfig.headerAuthorization)) {
        sanitizedHeaders[ApiConfig.headerAuthorization] = 'Bearer [REDACTED]';
      }
      if (sanitizedHeaders.containsKey(ApiConfig.headerApiKey)) {
        sanitizedHeaders[ApiConfig.headerApiKey] = '[REDACTED]';
      }

      final sanitizedData = _sanitizePayload(options.data);
      debugPrint(
        '--> ${options.method} ${options.uri}\n'
        '    Headers: $sanitizedHeaders\n'
        '    Body: $sanitizedData',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '<-- ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}\n'
        '    Response: ${_sanitizePayload(response.data)}',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '<-- ERROR ${err.response?.statusCode ?? 'NETWORK'} ${err.requestOptions.method} ${err.requestOptions.uri}\n'
        '    Type: ${err.type}\n'
        '    Error: ${err.message}',
      );
    }
    handler.next(err);
  }

  dynamic _sanitizePayload(dynamic data) {
    if (data == null) return null;
    if (data is FormData) {
      final fields = data.fields
          .map((e) => _sensitiveKeys.contains(e.key.toLowerCase())
              ? '${e.key}: [REDACTED]'
              : '${e.key}: ${e.value}')
          .join(', ');
      final files = data.files.map((e) => '${e.key}: <file: ${e.value.filename}>').join(', ');
      return 'FormData($fields; $files)';
    }
    if (data is Map) {
      final copy = <dynamic, dynamic>{};
      for (final entry in data.entries) {
        final keyStr = entry.key.toString().toLowerCase();
        if (_sensitiveKeys.contains(keyStr)) {
          copy[entry.key] = '[REDACTED]';
        } else if (entry.value is Map || entry.value is List) {
          copy[entry.key] = _sanitizePayload(entry.value);
        } else {
          copy[entry.key] = entry.value;
        }
      }
      return copy;
    }
    return data;
  }

  @visibleForTesting
  dynamic sanitizeForTesting(dynamic data) => _sanitizePayload(data);
}

/// Core API Client wrapping [Dio] with unified error translation, timeout policies,
/// request correlation, and security interceptors.
class ApiClient {
  final Dio _dio;

  ApiClient({
    String? baseUrl,
    AuthTokenProvider? tokenProvider,
    Dio? customDio,
    HttpClientAdapter? httpClientAdapter,
  }) : _dio = customDio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? ApiConfig.resolveBaseUrl(),
                connectTimeout: ApiConfig.connectTimeout,
                sendTimeout: ApiConfig.sendTimeout,
                receiveTimeout: ApiConfig.receiveTimeout,
                headers: {
                  ApiConfig.headerAccept: 'application/json',
                  ApiConfig.headerContentType: 'application/json',
                },
                responseType: ResponseType.json,
              ),
            ) {
    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }

    // Attach required interceptors
    _dio.interceptors.addAll([
      RequestIdInterceptor(),
      AuthInterceptor(tokenProvider: tokenProvider),
      SanitizedLoggingInterceptor(),
    ]);
  }

  /// Underlying [Dio] instance for low-level configuration or testing.
  Dio get dio => _dio;

  /// Current base URL configured for the client.
  String get baseUrl => _dio.options.baseUrl;

  /// Executes an HTTP GET request and translates failures into [ApiException].
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Executes an HTTP POST request and translates failures into [ApiException].
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Executes an HTTP PUT request and translates failures into [ApiException].
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Executes an HTTP PATCH request and translates failures into [ApiException].
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Executes an HTTP DELETE request and translates failures into [ApiException].
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Executes a multipart POST request for file and audio uploads.
  Future<Response<T>> postMultipart<T>(
    String path, {
    required FormData formData,
    Map<String, dynamic>? queryParameters,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: formData,
        queryParameters: queryParameters,
        options: Options(
          contentType: 'multipart/form-data',
        ),
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

/// Global Riverpod provider for [ApiClient].
final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(
    tokenProvider: tokenStorage,
  );
});
