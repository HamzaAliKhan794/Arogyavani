import 'package:dio/dio.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';
import 'auth_remote_data_source.dart';

/// Implementation of [AuthRemoteDataSource] active when real Supabase authentication
/// is requested but Supabase credentials (`SUPABASE_URL` and `SUPABASE_ANON_KEY`) are missing.
///
/// Prevents accidental silent fallback to fake authentication while providing clear,
/// actionable diagnostics to developers and users.
class UnconfiguredAuthRemoteDataSource implements AuthRemoteDataSource {
  static const String missingConfigMessage =
      'Supabase authentication is not configured. Please supply SUPABASE_URL and '
      'SUPABASE_ANON_KEY via --dart-define, or explicitly enable mock mode in development.';

  const UnconfiguredAuthRemoteDataSource();

  ApiException _error() => const ApiException(
        message: missingConfigMessage,
        errorCode: 'SUPABASE_NOT_CONFIGURED',
        statusCode: 500,
      );

  @override
  Future<void> sendPhoneOtp(String phone) async {
    throw _error();
  }

  @override
  Future<AuthSessionModel> verifyPhoneOtp(String phone, String token) async {
    throw _error();
  }

  @override
  Future<AuthUserModel?> getCurrentUser(String accessToken) async {
    throw _error();
  }

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) async {
    throw _error();
  }

  @override
  Future<void> signOut(String? accessToken) async {
    return;
  }

  @override
  Future<AuthSessionModel> authenticateShowcase({required String role}) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: ApiConfig.connectTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
      ),
    );
    try {
      final response = await dio.post(
        '${ApiConfig.baseUrl}/api/v1/auth/showcase-login',
        data: {'role': role},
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
