import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage_service.dart';
import '../data/auth_remote_data_source.dart';
import '../data/auth_repository.dart';
import '../data/fake_auth_remote_data_source.dart';
import '../data/supabase_auth_remote_data_source.dart';
import '../data/unconfigured_auth_remote_data_source.dart';
import '../models/auth_state.dart';
import '../models/user_role.dart';

/// Provider for the remote authentication data source.
///
/// Security-hardened resolution policy:
/// 1. Real Supabase authentication is the default.
/// 2. If [ApiConfig.isMockAuthEnabled] is explicitly enabled (strictly forbidden in release builds),
///    returns [FakeAuthRemoteDataSource].
/// 3. If Supabase configuration is missing in real mode, returns [UnconfiguredAuthRemoteDataSource]
///    to provide explicit configuration errors rather than silently activating mock authentication.
/// 4. If Supabase credentials are configured, returns [SupabaseAuthRemoteDataSource].
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  if (ApiConfig.isMockAuthEnabled) {
    return FakeAuthRemoteDataSource();
  }

  if (!ApiConfig.isSupabaseConfigured) {
    return const UnconfiguredAuthRemoteDataSource();
  }

  return SupabaseAuthRemoteDataSource(
    supabaseUrl: ApiConfig.envSupabaseUrl,
    anonKey: ApiConfig.envSupabaseAnonKey,
  );
});

/// Provider for the authentication repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remote = ref.watch(authRemoteDataSourceProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return AuthRepository(remoteDataSource: remote, tokenStorage: tokenStorage);
});

/// State notifier managing patient authentication state transitions,
/// session restoration, and OTP verification.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Attempt non-blocking session restoration on launch
    Future.microtask(() => restoreSession());
    return const AuthState(status: AuthStatus.initial);
  }

  /// Sets the active portal user role.
  void selectRole(UserRole role) {
    state = state.copyWith(role: role, errorMessage: null);
  }

  /// Clears any transient error message.
  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  /// Restores a previously saved session on app startup.
  Future<bool> restoreSession() async {
    final repo = ref.read(authRepositoryProvider);

    final hasSession = await repo.hasStoredSession();
    if (!hasSession) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isAuthenticated: false,
        isLoading: false,
      );
      return false;
    }

    state = state.copyWith(
      status: AuthStatus.restoringSession,
      isLoading: true,
      errorMessage: null,
    );

    try {
      final user = await repo.restoreSession();
      if (user != null) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          isAuthenticated: true,
          isLoading: false,
          user: user,
          phoneNumber: user.phone,
          role: UserRole.patient,
          errorMessage: null,
        );
        return true;
      } else {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          isAuthenticated: false,
          isLoading: false,
          user: null,
          errorMessage: null,
        );
        return false;
      }
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isAuthenticated: false,
        isLoading: false,
        user: null,
        errorMessage: null,
      );
      return false;
    }
  }

  /// Requests a 6-digit phone OTP from the authentication service.
  ///
  /// Prevents duplicate submissions while an existing request is in progress.
  Future<bool> sendOtp(String phone) async {
    if (state.isLoading) return false;

    final trimmed = phone.trim();
    if (trimmed.length < 10) {
      state = state.copyWith(
        status: AuthStatus.failure,
        errorMessage: 'Please enter a valid 10-digit mobile number.',
      );
      return false;
    }

    state = state.copyWith(
      status: AuthStatus.sendingOtp,
      isLoading: true,
      errorMessage: null,
    );

    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.sendOtp(trimmed);

      // Dev test OTP is exposed when mock remote is active or compile-time showcase OTP is configured
      final remote = ref.read(authRemoteDataSourceProvider);
      final String? testOtp = (remote is FakeAuthRemoteDataSource)
          ? remote.expectedOtp
          : (ApiConfig.envShowcaseTestOtp.trim().isNotEmpty
              ? ApiConfig.envShowcaseTestOtp.trim()
              : null);

      state = state.copyWith(
        status: AuthStatus.awaitingOtp,
        isLoading: false,
        phoneNumber: trimmed,
        devTestOtp: testOtp,
        errorMessage: null,
      );
      return true;
    } on ApiException catch (e) {
      String displayMessage = e.message;
      if (e.errorCode == 'phone_provider_disabled') {
        displayMessage =
            'Supabase Phone provider is disabled. Please enable Phone provider & configure test numbers in Supabase Dashboard.';
      }
      state = state.copyWith(
        status: AuthStatus.failure,
        isLoading: false,
        errorMessage: displayMessage,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.failure,
        isLoading: false,
        errorMessage: 'Failed to send OTP. Please check your network and try again.',
      );
      return false;
    }
  }

  /// Verifies the entered 6-digit OTP code against the authentication service.
  ///
  /// Prevents duplicate submissions while verification is in progress.
  Future<bool> verifyOtp(String otp) async {
    if (state.isLoading) return false;

    final trimmed = otp.trim();
    if (trimmed.length != 6) {
      state = state.copyWith(
        errorMessage: 'Please enter the 6-digit verification code.',
      );
      return false;
    }

    state = state.copyWith(
      status: AuthStatus.verifyingOtp,
      isLoading: true,
      errorMessage: null,
    );

    try {
      final repo = ref.read(authRepositoryProvider);
      final phone = state.phoneNumber ?? '';

      final session = await repo.verifyOtp(phone, trimmed);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        isAuthenticated: true,
        isLoading: false,
        user: session.user,
        errorMessage: null,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.awaitingOtp,
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.awaitingOtp,
        isLoading: false,
        errorMessage: 'Verification failed. Please try again.',
      );
      return false;
    }
  }

  /// Updates the onboarding workflow step.
  void setWorkflowStep(int step) {
    state = state.copyWith(workflowStep: step);
  }

  /// Authenticates into restricted Developer Mode showcase.
  Future<bool> enterDeveloperModeShowcase({UserRole role = UserRole.patient}) async {
    if (state.isLoading) return false;

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
    );

    try {
      final repo = ref.read(authRepositoryProvider);
      final roleStr = role == UserRole.doctor ? 'doctor' : 'patient';
      final session = await repo.authenticateShowcase(role: roleStr);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        isAuthenticated: true,
        isLoading: false,
        user: session.user,
        phoneNumber: session.user.phone,
        role: role,
        isShowcaseMode: true,
        errorMessage: null,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.failure,
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.failure,
        isLoading: false,
        errorMessage: 'Developer Mode login failed. Please verify the backend is running.',
      );
      return false;
    }
  }

  /// Signs out the user and securely purges tokens from local storage.
  Future<void> signOut() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signOut();
    } finally {
      state = const AuthState(status: AuthStatus.unauthenticated, isShowcaseMode: false);
    }
  }
}

/// Global provider for patient authentication.
final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
