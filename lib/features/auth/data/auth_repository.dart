import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage_service.dart';
import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';
import 'auth_remote_data_source.dart';

/// Repository orchestrating authentication operations, token persistence,
/// and session restoration.
class AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final TokenStorageService tokenStorage;

  AuthRepository({
    required this.remoteDataSource,
    required this.tokenStorage,
  });

  /// Requests a one-time password for the given phone number.
  Future<void> sendOtp(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.length < 10) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'INVALID_PHONE_NUMBER',
        message: 'Please enter a valid 10-digit mobile number.',
      );
    }
    await remoteDataSource.sendPhoneOtp(cleaned);
  }

  /// Verifies the OTP and securely persists the returned tokens.
  Future<AuthSessionModel> verifyOtp(String phone, String otp) async {
    final cleanedOtp = otp.trim();
    if (cleanedOtp.length != 6) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'INVALID_OTP_LENGTH',
        message: 'Please enter the complete 6-digit verification code.',
      );
    }

    final session = await remoteDataSource.verifyPhoneOtp(phone, cleanedOtp);

    // Persist credentials securely
    await tokenStorage.saveAccessToken(session.accessToken);
    await tokenStorage.saveRefreshToken(session.refreshToken);

    return session;
  }

  /// Attempts to restore a previously saved session on application launch.
  ///
  /// Returns the validated [AuthUserModel], or `null` if no valid session exists.
  Future<AuthUserModel?> restoreSession() async {
    final accessToken = await tokenStorage.getAccessToken();
    final refreshToken = await tokenStorage.getRefreshToken();

    if (accessToken == null || accessToken.trim().isEmpty) {
      return null;
    }

    try {
      // Validate access token against Supabase
      final user = await remoteDataSource.getCurrentUser(accessToken);
      if (user != null) {
        return user;
      }
    } on ApiException catch (e) {
      // If access token is expired, attempt silent refresh
      if (e.isUnauthorized && refreshToken != null && refreshToken.trim().isNotEmpty) {
        try {
          final refreshedSession = await refreshSession(refreshToken);
          return refreshedSession.user;
        } catch (_) {
          // Refresh token invalid or expired: clear local storage
          await tokenStorage.clearSession();
          return null;
        }
      } else {
        // Unrecoverable authentication rejection
        await tokenStorage.clearSession();
        return null;
      }
    } catch (_) {
      await tokenStorage.clearSession();
      return null;
    }

    return null;
  }

  /// Refreshes an expired access token using the stored refresh token.
  Future<AuthSessionModel> refreshSession(String refreshToken) async {
    try {
      final newSession = await remoteDataSource.refreshSession(refreshToken);
      await tokenStorage.saveAccessToken(newSession.accessToken);
      await tokenStorage.saveRefreshToken(newSession.refreshToken);
      return newSession;
    } catch (e) {
      await tokenStorage.clearSession();
      rethrow;
    }
  }

  /// Clears stored tokens and signs out from the authentication server.
  Future<void> signOut() async {
    final accessToken = await tokenStorage.getAccessToken();
    try {
      await remoteDataSource.signOut(accessToken);
    } finally {
      await tokenStorage.clearSession();
    }
  }

  /// Checks if credentials exist in secure storage.
  Future<bool> hasStoredSession() async {
    final token = await tokenStorage.getAccessToken();
    return token != null && token.trim().isNotEmpty;
  }

  /// Authenticates a Developer Mode showcase session and securely saves tokens.
  Future<AuthSessionModel> authenticateShowcase({required String role}) async {
    final session = await remoteDataSource.authenticateShowcase(role: role);
    await tokenStorage.saveAccessToken(session.accessToken);
    if (session.refreshToken.isNotEmpty) {
      await tokenStorage.saveRefreshToken(session.refreshToken);
    }
    return session;
  }
}
