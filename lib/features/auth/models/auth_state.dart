import 'auth_user_model.dart';
import 'user_role.dart';

/// Explicit lifecycle states for patient authentication.
enum AuthStatus {
  /// Initial idle state before session check
  initial,

  /// Validating or restoring cached JWT session on app startup
  restoringSession,

  /// Not authenticated (anonymous/guest)
  unauthenticated,

  /// Requesting OTP via Supabase Auth
  sendingOtp,

  /// OTP dispatched; waiting for patient to input 6-digit code
  awaitingOtp,

  /// Verifying input OTP with Supabase
  verifyingOtp,

  /// Successfully authenticated with a verified session
  authenticated,

  /// Refreshing an expired access token in the background
  refreshingSession,

  /// Authentication or network failure
  failure,
}

class AuthState {
  final AuthStatus status;
  final UserRole? role;
  final AuthUserModel? user;
  final String? phoneNumber;
  final String? devTestOtp;
  final String userName;
  final String? errorMessage;
  final int workflowStep; // 1: Symptoms, 2: Reports, 3: Summary, 4: Doctor
  final bool isShowcaseMode;
  final bool? _explicitLoading;
  final bool? _explicitAuthenticated;

  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.role = UserRole.patient,
    this.user,
    this.phoneNumber,
    this.devTestOtp,
    this.userName = 'Patient',
    this.errorMessage,
    this.workflowStep = 1,
    this.isShowcaseMode = false,
    bool? isLoading,
    bool? isAuthenticated,
  })  : _explicitLoading = isLoading,
        _explicitAuthenticated = isAuthenticated;

  /// Whether the user is authenticated.
  bool get isAuthenticated =>
      _explicitAuthenticated ??
      (status == AuthStatus.authenticated || status == AuthStatus.refreshingSession);

  /// Whether an asynchronous authentication operation is currently executing.
  bool get isLoading =>
      _explicitLoading ??
      (status == AuthStatus.sendingOtp ||
          status == AuthStatus.verifyingOtp ||
          status == AuthStatus.restoringSession ||
          status == AuthStatus.refreshingSession);

  /// Whether the flow is currently waiting for OTP verification.
  bool get isAwaitingOtp => status == AuthStatus.awaitingOtp;

  AuthState copyWith({
    AuthStatus? status,
    UserRole? role,
    AuthUserModel? user,
    String? phoneNumber,
    String? devTestOtp,
    bool? isAuthenticated,
    String? userName,
    bool? isLoading,
    String? errorMessage,
    int? workflowStep,
    bool? isShowcaseMode,
  }) {
    return AuthState(
      status: status ?? this.status,
      role: role ?? this.role,
      user: user ?? this.user,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      devTestOtp: devTestOtp ?? this.devTestOtp,
      isAuthenticated: isAuthenticated ?? _explicitAuthenticated,
      userName: userName ?? this.userName,
      isLoading: isLoading ?? _explicitLoading,
      errorMessage: errorMessage,
      workflowStep: workflowStep ?? this.workflowStep,
      isShowcaseMode: isShowcaseMode ?? this.isShowcaseMode,
    );
  }

  @override
  String toString() =>
      'AuthState(status: $status, role: $role, isAuthenticated: $isAuthenticated, isLoading: $isLoading, error: $errorMessage)';
}
