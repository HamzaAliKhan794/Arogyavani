import 'auth_user_model.dart';

/// Represents an active authentication session containing JWT tokens from Supabase Auth.
class AuthSessionModel {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final AuthUserModel user;

  const AuthSessionModel({
    required this.accessToken,
    required this.refreshToken,
    this.tokenType = 'bearer',
    this.expiresIn = 3600,
    required this.user,
  });

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'];
    final user = userMap is Map<String, dynamic>
        ? AuthUserModel.fromJson(userMap)
        : AuthUserModel(id: json['sub']?.toString() ?? '');

    return AuthSessionModel(
      accessToken: json['access_token']?.toString() ?? '',
      refreshToken: json['refresh_token']?.toString() ?? '',
      tokenType: json['token_type']?.toString() ?? 'bearer',
      expiresIn: int.tryParse(json['expires_in']?.toString() ?? '') ?? 3600,
      user: user,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': tokenType,
      'expires_in': expiresIn,
      'user': user.toJson(),
    };
  }

  @override
  String toString() => 'AuthSessionModel(tokenType: $tokenType, expiresIn: $expiresIn, user: $user)';
}
