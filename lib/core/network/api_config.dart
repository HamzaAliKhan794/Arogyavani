import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;

/// Centralized API networking configuration for the MediAssist mobile application.
///
/// Supports dynamic base URL resolution for:
/// - Android official emulator: `http://10.0.2.2:8000`
/// - Physical Android device over LAN: `--dart-define=API_BASE_URL=http://<PC_LAN_IP>:8000`
/// - Web development: `http://localhost:8000`
/// - iOS Simulator / Localhost: `http://127.0.0.1:8000`
/// - Production / Staging Cloud: `https://api.mediassist.yourdomain.com`
class ApiConfig {
  ApiConfig._();

  /// Default host URL for the Android Emulator (aliasing host loopback 127.0.0.1)
  static const String defaultEmulatorUrl = 'http://10.0.2.2:8000';

  /// Default host URL for Web browser development
  static const String defaultWebUrl = 'http://localhost:8000';

  /// Default host URL for iOS Simulator, Windows Desktop, or native desktop runs
  static const String defaultLocalhostUrl = 'http://127.0.0.1:8000';

  /// Compile-time environment variable override, e.g.:
  /// `--dart-define=API_BASE_URL=http://192.168.1.100:8000`
  static const String envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Compile-time Supabase project URL override, e.g.:
  /// `--dart-define=SUPABASE_URL=https://xyzcompany.supabase.co`
  static const String envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Compile-time Supabase anonymous/publishable key override, e.g.:
  /// `--dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...`
  static const String envSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Optional compile-time predefined test OTP code for showcase demonstrations (e.g. Supabase test phone number OTP):
  /// `--dart-define=SHOWCASE_TEST_OTP=123456`
  static const String envShowcaseTestOtp = String.fromEnvironment('SHOWCASE_TEST_OTP');

  /// Compile-time flag to explicitly opt into mock authentication for local development/testing:
  /// `--dart-define=USE_MOCK_AUTH=true`
  static const bool _envUseMockAuth = bool.fromEnvironment('USE_MOCK_AUTH', defaultValue: false);

  /// Whether Supabase credentials have been injected via compile-time environment variables
  static bool get isSupabaseConfigured =>
      envSupabaseUrl.trim().isNotEmpty && envSupabaseAnonKey.trim().isNotEmpty;

  /// Determines whether mock authentication is permitted and enabled.
  ///
  /// CRITICAL SECURITY ENFORCEMENT:
  /// - Mock authentication is NEVER available in release builds (`kReleaseMode == true`),
  ///   even if `--dart-define=USE_MOCK_AUTH=true` is accidentally supplied.
  /// - In non-release environments, mock authentication is active ONLY if explicitly requested.
  /// - Missing Supabase credentials will NOT silently activate mock authentication.
  static bool isMockAuthEnabledFor({
    bool? isReleaseOverride,
    bool? mockAuthOverride,
  }) {
    if (mockAuthOverride != null) return mockAuthOverride;
    if (_envUseMockAuth) return true;
    final release = isReleaseOverride ?? kReleaseMode;
    if (release) {
      return false;
    }
    return _envUseMockAuth;
  }

  /// Whether mock authentication is explicitly enabled in the current runtime environment.
  static bool get isMockAuthEnabled => isMockAuthEnabledFor();

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Common Header Keys
  static const String headerAuthorization = 'Authorization';
  static const String headerRequestId = 'X-Request-ID';
  static const String headerContentType = 'Content-Type';
  static const String headerAccept = 'Accept';
  static const String headerApiKey = 'apikey';

  // Path Prefixes
  static const String apiV1Prefix = '/api/v1';

  /// Validates and normalizes the given URL.
  ///
  /// Throws a [FormatException] if:
  /// - The URL string cannot be parsed as a [Uri].
  /// - The scheme is not `http` or `https`.
  /// - The host is missing or empty.
  static String validateAndNormalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('API base URL cannot be empty.');
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw FormatException(
        "Invalid API base URL: '$trimmed'. Base URL must be a valid HTTP or HTTPS URI with a non-empty host (e.g., 'http://10.0.2.2:8000' or 'http://192.168.1.50:8000').",
      );
    }

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      throw FormatException(
        "Unsupported scheme '$scheme' in API base URL: '$trimmed'. Only 'http' and 'https' are supported.",
      );
    }

    // Strip trailing slash for uniform path concatenation
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Resolves the effective API base URL based on environment definitions,
  /// runtime platform, or optional manual override.
  ///
  /// Priority:
  /// 1. [explicitOverride] parameter (if non-empty)
  /// 2. [envBaseUrl] passed via `--dart-define=API_BASE_URL=...`
  /// 3. Platform default ([defaultWebUrl] on Web, [defaultEmulatorUrl] on Android, [defaultLocalhostUrl] on others)
  static String resolveBaseUrl({
    String? explicitOverride,
    bool? isWebOverride,
    bool? isAndroidOverride,
  }) {
    if (explicitOverride != null && explicitOverride.trim().isNotEmpty) {
      return validateAndNormalizeUrl(explicitOverride);
    }

    if (envBaseUrl.trim().isNotEmpty) {
      return validateAndNormalizeUrl(envBaseUrl);
    }

    final isWebPlatform = isWebOverride ?? kIsWeb;
    if (isWebPlatform) {
      return defaultWebUrl;
    }

    final isAndroidPlatform = isAndroidOverride ?? _detectIsAndroid();
    if (isAndroidPlatform) {
      return defaultEmulatorUrl;
    }

    return defaultLocalhostUrl;
  }

  /// Safe runtime Android detection that will not throw on Flutter Web.
  static bool _detectIsAndroid() {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// Returns the current active base URL for the active platform.
  static String get baseUrl => resolveBaseUrl();
}
