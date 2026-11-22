import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/fake_auth_remote_data_source.dart';
import '../../auth/data/unconfigured_auth_remote_data_source.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/api_doctor_remote_data_source.dart';
import '../data/doctor_remote_data_source.dart';
import '../data/doctor_repository.dart';
import '../data/fake_doctor_remote_data_source.dart';
import '../models/doctor_models.dart';

/// Provider for the remote doctor data source.
final doctorRemoteDataSourceProvider = Provider<DoctorRemoteDataSource>((ref) {
  final authRemote = ref.watch(authRemoteDataSourceProvider);
  if (authRemote is FakeAuthRemoteDataSource ||
      authRemote is UnconfiguredAuthRemoteDataSource ||
      ApiConfig.isMockAuthEnabled) {
    return FakeDoctorRemoteDataSource();
  }
  final client = ref.watch(apiClientProvider);
  return ApiDoctorRemoteDataSource(apiClient: client);
});

/// Provider for the doctor repository.
final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  final remote = ref.watch(doctorRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return DoctorRepository(
    remoteDataSource: remote,
    authRepository: authRepo,
  );
});

/// Immutable state holding doctor profile, verification status, QR redemption, and shared records.
@immutable
class DoctorState {
  final DoctorProfileResponse? profile;
  final bool isLoadingProfile;
  final String? profileError;

  final bool isUpdatingProfile;
  final String? updateProfileError;

  final DoctorVerificationStatusResponse? verificationStatus;
  final bool isLoadingVerification;
  final String? verificationError;

  final bool isRedeeming;
  final String? redeemError;
  final String? redeemErrorCode;
  final DoctorShareRedeemResponse? lastRedeemResult;

  final List<DoctorSharedRecordSummaryResponse> sharedRecords;
  final bool isLoadingSharedRecords;
  final String? sharedRecordsError;

  final DoctorSharedClinicalRecordsResponse? selectedRecordDetail;
  final bool isLoadingDetail;
  final String? detailError;

  const DoctorState({
    this.profile,
    this.isLoadingProfile = false,
    this.profileError,
    this.isUpdatingProfile = false,
    this.updateProfileError,
    this.verificationStatus,
    this.isLoadingVerification = false,
    this.verificationError,
    this.isRedeeming = false,
    this.redeemError,
    this.redeemErrorCode,
    this.lastRedeemResult,
    this.sharedRecords = const [],
    this.isLoadingSharedRecords = false,
    this.sharedRecordsError,
    this.selectedRecordDetail,
    this.isLoadingDetail = false,
    this.detailError,
  });

  bool get isDoctorVerified =>
      profile?.isVerified ?? (verificationStatus?.isVerified ?? false);

  DoctorState copyWith({
    DoctorProfileResponse? profile,
    bool clearProfile = false,
    bool? isLoadingProfile,
    String? profileError,
    bool clearProfileError = false,
    bool? isUpdatingProfile,
    String? updateProfileError,
    bool clearUpdateProfileError = false,
    DoctorVerificationStatusResponse? verificationStatus,
    bool clearVerificationStatus = false,
    bool? isLoadingVerification,
    String? verificationError,
    bool clearVerificationError = false,
    bool? isRedeeming,
    String? redeemError,
    bool clearRedeemError = false,
    String? redeemErrorCode,
    bool clearRedeemErrorCode = false,
    DoctorShareRedeemResponse? lastRedeemResult,
    bool clearLastRedeemResult = false,
    List<DoctorSharedRecordSummaryResponse>? sharedRecords,
    bool? isLoadingSharedRecords,
    String? sharedRecordsError,
    bool clearSharedRecordsError = false,
    DoctorSharedClinicalRecordsResponse? selectedRecordDetail,
    bool clearSelectedRecordDetail = false,
    bool? isLoadingDetail,
    String? detailError,
    bool clearDetailError = false,
  }) {
    return DoctorState(
      profile: clearProfile ? null : (profile ?? this.profile),
      isLoadingProfile: isLoadingProfile ?? this.isLoadingProfile,
      profileError: clearProfileError ? null : (profileError ?? this.profileError),
      isUpdatingProfile: isUpdatingProfile ?? this.isUpdatingProfile,
      updateProfileError: clearUpdateProfileError ? null : (updateProfileError ?? this.updateProfileError),
      verificationStatus: clearVerificationStatus ? null : (verificationStatus ?? this.verificationStatus),
      isLoadingVerification: isLoadingVerification ?? this.isLoadingVerification,
      verificationError: clearVerificationError ? null : (verificationError ?? this.verificationError),
      isRedeeming: isRedeeming ?? this.isRedeeming,
      redeemError: clearRedeemError ? null : (redeemError ?? this.redeemError),
      redeemErrorCode: clearRedeemErrorCode ? null : (redeemErrorCode ?? this.redeemErrorCode),
      lastRedeemResult: clearLastRedeemResult ? null : (lastRedeemResult ?? this.lastRedeemResult),
      sharedRecords: sharedRecords ?? this.sharedRecords,
      isLoadingSharedRecords: isLoadingSharedRecords ?? this.isLoadingSharedRecords,
      sharedRecordsError: clearSharedRecordsError ? null : (sharedRecordsError ?? this.sharedRecordsError),
      selectedRecordDetail: clearSelectedRecordDetail ? null : (selectedRecordDetail ?? this.selectedRecordDetail),
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
    );
  }
}

/// Notifier managing doctor authentication verification, profile updates,
/// QR token redemption, and shared records access.
class DoctorNotifier extends Notifier<DoctorState> {
  @override
  DoctorState build() {
    return const DoctorState();
  }

  DoctorRepository get _repository => ref.read(doctorRepositoryProvider);

  /// Loads the authenticated doctor's professional profile.
  Future<void> loadProfile() async {
    state = state.copyWith(
      isLoadingProfile: true,
      clearProfileError: true,
    );

    try {
      final p = await _repository.getProfile();
      state = state.copyWith(
        isLoadingProfile: false,
        profile: p,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingProfile: false,
        profileError: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingProfile: false,
        profileError: 'Failed to load doctor profile: $e',
      );
    }
  }

  /// Updates permitted doctor profile attributes.
  Future<bool> updateProfile(DoctorProfileUpdate update) async {
    state = state.copyWith(
      isUpdatingProfile: true,
      clearUpdateProfileError: true,
    );

    try {
      final updated = await _repository.updateProfile(update);
      state = state.copyWith(
        isUpdatingProfile: false,
        profile: updated,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isUpdatingProfile: false,
        updateProfileError: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isUpdatingProfile: false,
        updateProfileError: 'Failed to update doctor profile: $e',
      );
      return false;
    }
  }

  /// Loads council verification status for the doctor.
  Future<void> loadVerificationStatus() async {
    state = state.copyWith(
      isLoadingVerification: true,
      clearVerificationError: true,
    );

    try {
      final status = await _repository.getVerificationStatus();
      state = state.copyWith(
        isLoadingVerification: false,
        verificationStatus: status,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingVerification: false,
        verificationError: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingVerification: false,
        verificationError: 'Failed to inspect verification status: $e',
      );
    }
  }

  /// Redeems a scanned or entered patient QR token.
  /// Prevents duplicate redemption submissions while an operation is pending.
  Future<DoctorShareRedeemResponse?> redeemShare({
    required String qrToken,
    String? pin,
  }) async {
    if (state.isRedeeming) {
      return null;
    }

    state = state.copyWith(
      isRedeeming: true,
      clearRedeemError: true,
      clearRedeemErrorCode: true,
    );

    try {
      final request = DoctorShareRedeemRequest(
        qrToken: qrToken,
        pin: pin,
      );

      final result = await _repository.redeemShare(request);

      state = state.copyWith(
        isRedeeming: false,
        lastRedeemResult: result,
      );

      // Refresh shared records list and load record detail
      loadSharedRecords();
      loadSharedRecordDetail(result.shareId);

      return result;
    } on ApiException catch (e) {
      state = state.copyWith(
        isRedeeming: false,
        redeemError: e.message,
        redeemErrorCode: e.errorCode,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isRedeeming: false,
        redeemError: 'Failed to redeem QR code: $e',
      );
      return null;
    }
  }

  /// Lists active patient record shares accessible to the doctor.
  Future<void> loadSharedRecords() async {
    state = state.copyWith(
      isLoadingSharedRecords: true,
      clearSharedRecordsError: true,
    );

    try {
      final records = await _repository.listSharedRecords();
      state = state.copyWith(
        isLoadingSharedRecords: false,
        sharedRecords: records,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingSharedRecords: false,
        sharedRecordsError: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingSharedRecords: false,
        sharedRecordsError: 'Failed to load shared records: $e',
      );
    }
  }

  /// Loads detailed clinical records for a specific share grant.
  Future<DoctorSharedClinicalRecordsResponse?> loadSharedRecordDetail(String shareId) async {
    state = state.copyWith(
      isLoadingDetail: true,
      clearDetailError: true,
    );

    try {
      final detail = await _repository.getSharedRecordDetail(shareId);
      state = state.copyWith(
        isLoadingDetail: false,
        selectedRecordDetail: detail,
      );
      return detail;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingDetail: false,
        detailError: e.message,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isLoadingDetail: false,
        detailError: 'Failed to load shared record details: $e',
      );
      return null;
    }
  }

  /// Clears transient error states.
  void clearErrors() {
    state = state.copyWith(
      clearProfileError: true,
      clearUpdateProfileError: true,
      clearVerificationError: true,
      clearRedeemError: true,
      clearRedeemErrorCode: true,
      clearSharedRecordsError: true,
      clearDetailError: true,
    );
  }
}

/// Main Riverpod provider for doctor operations, verification status, and shared records.
final doctorProvider = NotifierProvider<DoctorNotifier, DoctorState>(
  DoctorNotifier.new,
);
