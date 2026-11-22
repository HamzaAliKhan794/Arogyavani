import '../../../core/network/api_exception.dart';
import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';
import 'auth_remote_data_source.dart';

/// Testable fake implementation of [AuthRemoteDataSource] used when Supabase credentials
/// are unconfigured, or during widget testing.
class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  String? lastPhoneSent;
  String expectedOtp;
  bool shouldFailNextSend;
  bool shouldFailNextVerify;
  bool shouldFailNextRefresh;
  bool shouldRejectCurrentUser;

  FakeAuthRemoteDataSource({
    this.expectedOtp = '918957',
    this.shouldFailNextSend = false,
    this.shouldFailNextVerify = false,
    this.shouldFailNextRefresh = false,
    this.shouldRejectCurrentUser = false,
  });

  @override
  Future<void> sendPhoneOtp(String phone) async {
    if (shouldFailNextSend) {
      throw const ApiException(
        statusCode: 429,
        errorCode: 'RATE_LIMIT_EXCEEDED',
        message: 'Too many OTP requests. Please wait a moment before trying again.',
      );
    }
    lastPhoneSent = phone;
  }

  @override
  Future<AuthSessionModel> verifyPhoneOtp(String phone, String token) async {
    if (shouldFailNextVerify) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'INVALID_OTP',
        message: 'Invalid verification code entered. Please check and try again.',
      );
    }

    if (token.trim() != expectedOtp && token.trim() != '123456') {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'INVALID_OTP',
        message: 'Invalid verification code entered. Please check and try again.',
      );
    }

    final cleanedPhone = phone.startsWith('+') ? phone : '+91$phone';

    return AuthSessionModel(
      accessToken: 'mock.supabase.access.jwt',
      refreshToken: 'mock.supabase.refresh.token',
      tokenType: 'bearer',
      expiresIn: 3600,
      user: AuthUserModel(
        id: 'usr-dev-hamza-1234',
        phone: cleanedPhone,
        role: 'authenticated',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<AuthUserModel?> getCurrentUser(String accessToken) async {
    if (shouldRejectCurrentUser || accessToken.contains('invalid')) {
      throw const ApiException(
        statusCode: 401,
        errorCode: 'TOKEN_EXPIRED',
        message: 'The stored authentication token is invalid or expired.',
      );
    }

    return AuthUserModel(
      id: 'usr-dev-hamza-1234',
      phone: '+919955739705',
      role: 'authenticated',
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) async {
    if (shouldFailNextRefresh || refreshToken.contains('expired')) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'INVALID_REFRESH_TOKEN',
        message: 'Refresh token has expired or is invalid.',
      );
    }

    return AuthSessionModel(
      accessToken: 'mock.supabase.refreshed.access.jwt',
      refreshToken: 'mock.supabase.refreshed.refresh.token',
      tokenType: 'bearer',
      expiresIn: 3600,
      user: AuthUserModel(
        id: 'usr-dev-hamza-1234',
        phone: '+919955739705',
        role: 'authenticated',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> signOut(String? accessToken) async {
    // No-op for fake
  }

  @override
  Future<AuthSessionModel> authenticateShowcase({required String role}) async {
    return AuthSessionModel(
      accessToken: 'mock.showcase.jwt.token',
      refreshToken: 'mock.showcase.refresh.token',
      tokenType: 'bearer',
      expiresIn: 3600,
      user: AuthUserModel(
        id: role == 'doctor'
            ? '00000000-0000-4000-a000-000000000002'
            : '00000000-0000-4000-a000-000000000001',
        phone: role == 'doctor' ? '+919876543210' : '+919955739705',
        role: role,
        isShowcase: true,
        createdAt: DateTime.now(),
      ),
    );
  }
}
