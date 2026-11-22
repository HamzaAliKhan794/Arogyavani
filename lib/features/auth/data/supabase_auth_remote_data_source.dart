import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';
import 'auth_remote_data_source.dart';

/// Implementation of [AuthRemoteDataSource] integrating directly with Supabase Auth REST API.
class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  final Dio _dio;
  final String _supabaseUrl;
  final String anonKey;

  SupabaseAuthRemoteDataSource({
    required String supabaseUrl,
    required this.anonKey,
    Dio? dio,
    HttpClientAdapter? httpClientAdapter,
  })  : _supabaseUrl = ApiConfig.validateAndNormalizeUrl(supabaseUrl),
        _dio = dio ??
            Dio(
              BaseOptions(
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
    // Attach logging and request correlation interceptors
    _dio.interceptors.addAll([
      RequestIdInterceptor(),
      SanitizedLoggingInterceptor(),
    ]);
  }

  /// Normalizes a phone number to standard E.164 format (defaults to India +91 if missing).
  String normalizePhone(String rawPhone) {
    final cleaned = rawPhone.replaceAll(RegExp(r'[\s\-\(\)]'), '').trim();
    if (cleaned.startsWith('+')) {
      return cleaned;
    }
    if (cleaned.length == 10) {
      return '+91$cleaned';
    }
    if (cleaned.startsWith('91') && cleaned.length == 12) {
      return '+$cleaned';
    }
    return '+$cleaned';
  }

  Map<String, String> _buildHeaders({String? accessToken}) {
    final effectiveBearerToken = (accessToken != null && accessToken.trim().isNotEmpty)
        ? accessToken.trim()
        : anonKey;

    return <String, String>{
      ApiConfig.headerApiKey: anonKey,
      ApiConfig.headerAuthorization: 'Bearer $effectiveBearerToken',
      ApiConfig.headerContentType: 'application/json',
      ApiConfig.headerAccept: 'application/json',
    };
  }

  @override
  Future<void> sendPhoneOtp(String phone) async {
    final normalized = normalizePhone(phone);
    final url = '$_supabaseUrl/auth/v1/otp';

    try {
      await _dio.post(
        url,
        data: {
          'phone': normalized,
          'channel': 'sms',
        },
        options: Options(
          headers: _buildHeaders(),
        ),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AuthSessionModel> verifyPhoneOtp(String phone, String token) async {
    final normalized = normalizePhone(phone);
    final url = '$_supabaseUrl/auth/v1/verify';

    try {
      final response = await _dio.post(
        url,
        data: {
          'type': 'sms',
          'phone': normalized,
          'token': token.trim(),
        },
        options: Options(
          headers: _buildHeaders(),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AuthSessionModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: 'INVALID_RESPONSE',
        message: 'Invalid response envelope received from authentication server.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AuthUserModel?> getCurrentUser(String accessToken) async {
    final url = '$_supabaseUrl/auth/v1/user';

    try {
      final response = await _dio.get(
        url,
        options: Options(
          headers: _buildHeaders(accessToken: accessToken),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AuthUserModel.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) async {
    final url = '$_supabaseUrl/auth/v1/token?grant_type=refresh_token';

    try {
      final response = await _dio.post(
        url,
        data: {
          'refresh_token': refreshToken.trim(),
        },
        options: Options(
          headers: _buildHeaders(),
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AuthSessionModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: 'INVALID_RESPONSE',
        message: 'Invalid response envelope received during session refresh.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> signOut(String? accessToken) async {
    if (accessToken == null || accessToken.trim().isEmpty) return;

    final url = '$_supabaseUrl/auth/v1/logout';
    try {
      await _dio.post(
        url,
        options: Options(
          headers: _buildHeaders(accessToken: accessToken),
        ),
      );
    } on DioException {
      // Swallowed: Local session will be removed regardless of server-side logout reachability
    }
  }

  @override
  Future<AuthSessionModel> authenticateShowcase({required String role}) async {
    final backendUrl = ApiConfig.baseUrl;
    final url = '$backendUrl/api/v1/auth/showcase-login';

    try {
      final response = await _dio.post(
        url,
        data: {
          'role': role,
        },
        options: Options(
          headers: {
            ApiConfig.headerContentType: 'application/json',
            ApiConfig.headerAccept: 'application/json',
          },
        ),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AuthSessionModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: 'INVALID_RESPONSE',
        message: 'Invalid response envelope received from showcase authentication endpoint.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
