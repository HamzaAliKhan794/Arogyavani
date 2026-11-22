import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';

/// Contract defining remote authentication operations for the patient flow.
abstract class AuthRemoteDataSource {
  /// Dispatches a phone OTP to the given E.164 phone number.
  Future<void> sendPhoneOtp(String phone);

  /// Verifies the OTP and returns the authenticated Supabase session.
  Future<AuthSessionModel> verifyPhoneOtp(String phone, String token);

  /// Validates the current access token and fetches the user identity.
  Future<AuthUserModel?> getCurrentUser(String accessToken);

  /// Exchanges a refresh token for a fresh access and refresh token pair.
  Future<AuthSessionModel> refreshSession(String refreshToken);

  /// Revokes the current session on the authentication server.
  Future<void> signOut(String? accessToken);

  /// Authenticates a restricted Developer Mode showcase session via the MediAssist backend.
  Future<AuthSessionModel> authenticateShowcase({required String role});
}
