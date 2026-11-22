import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provider for the secure token storage service.
final tokenStorageProvider = Provider<TokenStorageService>((ref) {
  return TokenStorageService();
});

/// Abstract contract for providing authentication tokens to network interceptors.
abstract class AuthTokenProvider {
  /// Asynchronously retrieves the current active access token, or `null` if unauthenticated.
  Future<String?> getAccessToken();
}

/// Service managing encrypted persistent storage of authentication credentials.
///
/// Implements [AuthTokenProvider] so it can be injected directly into the Dio
/// authorization interceptor.
///
/// Uses [FlutterSecureStorage] with Android Keystore (AES-GCM encryption)
/// and iOS Keychain. Features an in-memory cache for fast and reliable reads.
class TokenStorageService implements AuthTokenProvider {
  final FlutterSecureStorage _storage;
  final Map<String, String> _memoryCache = {};

  TokenStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? _createDefaultStorage();

  static FlutterSecureStorage _createDefaultStorage() {
    if (!kIsWeb) {
      try {
        if (Platform.environment.containsKey('FLUTTER_TEST')) {
          // ignore: invalid_use_of_visible_for_testing_member
          FlutterSecureStorage.setMockInitialValues({});
        }
      } catch (_) {}
    }
    return const FlutterSecureStorage(
      aOptions: AndroidOptions(
        resetOnError: true,
      ),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock,
      ),
    );
  }

  static const String _accessTokenKey = 'mediassist_access_token';
  static const String _refreshTokenKey = 'mediassist_refresh_token';

  /// Securely stores the Supabase access token (JWT).
  Future<void> saveAccessToken(String token) async {
    _memoryCache[_accessTokenKey] = token;
    try {
      await _storage.write(key: _accessTokenKey, value: token);
    } catch (_) {}
  }

  /// Retrieves the stored access token, or `null` if none exists.
  @override
  Future<String?> getAccessToken() async {
    if (_memoryCache.containsKey(_accessTokenKey)) {
      return _memoryCache[_accessTokenKey];
    }
    try {
      final val = await _storage.read(key: _accessTokenKey);
      if (val != null) {
        _memoryCache[_accessTokenKey] = val;
      }
      return val;
    } catch (_) {
      return null;
    }
  }

  /// Securely stores the Supabase refresh token.
  Future<void> saveRefreshToken(String token) async {
    _memoryCache[_refreshTokenKey] = token;
    try {
      await _storage.write(key: _refreshTokenKey, value: token);
    } catch (_) {}
  }

  /// Retrieves the stored refresh token, or `null` if none exists.
  Future<String?> getRefreshToken() async {
    if (_memoryCache.containsKey(_refreshTokenKey)) {
      return _memoryCache[_refreshTokenKey];
    }
    try {
      final val = await _storage.read(key: _refreshTokenKey);
      if (val != null) {
        _memoryCache[_refreshTokenKey] = val;
      }
      return val;
    } catch (_) {
      return null;
    }
  }

  /// Securely stores both access token and refresh token simultaneously.
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    await saveAccessToken(accessToken);
    await saveRefreshToken(refreshToken);
  }

  /// Securely removes both access and refresh tokens from storage.
  Future<void> clearSession() async {
    _memoryCache.clear();
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } catch (_) {}
  }
}
