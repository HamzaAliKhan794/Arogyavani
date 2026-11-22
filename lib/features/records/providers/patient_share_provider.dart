import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/fake_auth_remote_data_source.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/api_patient_share_remote_data_source.dart';
import '../data/fake_patient_share_remote_data_source.dart';
import '../data/patient_share_remote_data_source.dart';
import '../data/patient_share_repository.dart';
import '../models/patient_share_model.dart';

/// Provider for the remote patient share data source.
final patientShareRemoteDataSourceProvider = Provider<PatientShareRemoteDataSource>((ref) {
  final authRemote = ref.watch(authRemoteDataSourceProvider);
  if (authRemote is FakeAuthRemoteDataSource || ApiConfig.isMockAuthEnabled) {
    return FakePatientShareRemoteDataSource();
  }
  final client = ref.watch(apiClientProvider);
  return ApiPatientShareRemoteDataSource(apiClient: client);
});

/// Provider for the patient share repository.
final patientShareRepositoryProvider = Provider<PatientShareRepository>((ref) {
  final remote = ref.watch(patientShareRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return PatientShareRepository(
    remoteDataSource: remote,
    authRepository: authRepo,
  );
});

/// Immutable state for patient record sharing, consent, and revocation.
@immutable
class PatientShareState {
  final bool isCreating;
  final String? createError;
  final PatientShareCreateResponse? activeCreatedShare;
  final String? activeQrToken; // Ephemeral in-memory plaintext token for QR rendering

  final bool isLoadingList;
  final String? listError;
  final List<PatientShareSummaryResponse> sharesList;

  final bool isLoadingDetail;
  final String? detailError;
  final PatientShareDetailResponse? selectedShareDetail;

  final bool isRevoking;
  final String? revokeError;
  final PatientShareRevokeResponse? lastRevokedResponse;

  const PatientShareState({
    this.isCreating = false,
    this.createError,
    this.activeCreatedShare,
    this.activeQrToken,
    this.isLoadingList = false,
    this.listError,
    this.sharesList = const [],
    this.isLoadingDetail = false,
    this.detailError,
    this.selectedShareDetail,
    this.isRevoking = false,
    this.revokeError,
    this.lastRevokedResponse,
  });

  bool get hasActiveShare =>
      activeCreatedShare != null &&
      !activeCreatedShare!.isExpired &&
      activeCreatedShare!.status == ShareStatuses.active;

  PatientShareState copyWith({
    bool? isCreating,
    String? createError,
    bool clearCreateError = false,
    PatientShareCreateResponse? activeCreatedShare,
    bool clearActiveCreatedShare = false,
    String? activeQrToken,
    bool clearActiveQrToken = false,
    bool? isLoadingList,
    String? listError,
    bool clearListError = false,
    List<PatientShareSummaryResponse>? sharesList,
    bool? isLoadingDetail,
    String? detailError,
    bool clearDetailError = false,
    PatientShareDetailResponse? selectedShareDetail,
    bool clearSelectedShareDetail = false,
    bool? isRevoking,
    String? revokeError,
    bool clearRevokeError = false,
    PatientShareRevokeResponse? lastRevokedResponse,
  }) {
    return PatientShareState(
      isCreating: isCreating ?? this.isCreating,
      createError: clearCreateError ? null : (createError ?? this.createError),
      activeCreatedShare: clearActiveCreatedShare
          ? null
          : (activeCreatedShare ?? this.activeCreatedShare),
      activeQrToken: clearActiveQrToken
          ? null
          : (activeQrToken ?? this.activeQrToken),
      isLoadingList: isLoadingList ?? this.isLoadingList,
      listError: clearListError ? null : (listError ?? this.listError),
      sharesList: sharesList ?? this.sharesList,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
      selectedShareDetail: clearSelectedShareDetail
          ? null
          : (selectedShareDetail ?? this.selectedShareDetail),
      isRevoking: isRevoking ?? this.isRevoking,
      revokeError: clearRevokeError ? null : (revokeError ?? this.revokeError),
      lastRevokedResponse: lastRevokedResponse ?? this.lastRevokedResponse,
    );
  }
}

/// Notifier managing patient QR sharing workflows, transient token hygiene,
/// consent confirmation, and immediate revocation.
class PatientShareNotifier extends Notifier<PatientShareState> {
  @override
  PatientShareState build() {
    return const PatientShareState();
  }

  PatientShareRepository get _repository => ref.read(patientShareRepositoryProvider);

  /// Creates a time-bounded QR record share grant.
  /// Requires explicit patient consent confirmation before dispatching.
  Future<PatientShareCreateResponse?> createShare({
    required String doctorId,
    String shareScope = ShareScopes.fullSummary,
    List<String> allowedCategories = const ['all'],
    String purposeOfAccess = ConsentPurposes.consultation,
    String? pin,
    String? targetConsultationId,
    required bool consentConfirmed,
  }) async {
    if (!consentConfirmed) {
      state = state.copyWith(
        createError: 'Explicit patient consent is required before generating record share.',
      );
      return null;
    }

    state = state.copyWith(
      isCreating: true,
      clearCreateError: true,
    );

    try {
      final request = PatientShareCreateRequest(
        doctorId: doctorId,
        shareScope: shareScope,
        allowedCategories: allowedCategories,
        purposeOfAccess: purposeOfAccess,
        pin: pin,
        targetConsultationId: targetConsultationId,
      );

      final response = await _repository.createShare(request);

      // Prepend to current shares list if loaded
      final updatedList = [
        response.toSummary(),
        ...state.sharesList.where((s) => s.id != response.id),
      ];

      state = state.copyWith(
        isCreating: false,
        activeCreatedShare: response,
        activeQrToken: response.qrToken,
        sharesList: updatedList,
      );
      return response;
    } on ApiException catch (e) {
      state = state.copyWith(
        isCreating: false,
        createError: e.message,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isCreating: false,
        createError: 'Failed to initiate doctor QR share: $e',
      );
      return null;
    }
  }

  /// Lists all record shares owned by the patient.
  Future<void> listShares() async {
    state = state.copyWith(
      isLoadingList: true,
      clearListError: true,
    );

    try {
      final shares = await _repository.listShares();
      state = state.copyWith(
        isLoadingList: false,
        sharesList: shares,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingList: false,
        listError: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingList: false,
        listError: 'Failed to retrieve record shares: $e',
      );
    }
  }

  /// Retrieves details of a specific record share.
  Future<PatientShareDetailResponse?> getShareDetail(String shareId) async {
    state = state.copyWith(
      isLoadingDetail: true,
      clearDetailError: true,
    );

    try {
      final detail = await _repository.getShareDetail(shareId);
      state = state.copyWith(
        isLoadingDetail: false,
        selectedShareDetail: detail,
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
        detailError: 'Failed to load share detail: $e',
      );
      return null;
    }
  }

  /// Immediately revokes a record share and invalidates active doctor sessions.
  Future<bool> revokeShare(String shareId) async {
    state = state.copyWith(
      isRevoking: true,
      clearRevokeError: true,
    );

    try {
      final response = await _repository.revokeShare(shareId);

      // Update in activeCreatedShare if matching
      PatientShareCreateResponse? updatedActive = state.activeCreatedShare;
      if (updatedActive != null && updatedActive.id == shareId) {
        updatedActive = PatientShareCreateResponse(
          id: updatedActive.id,
          patientId: updatedActive.patientId,
          doctorId: updatedActive.doctorId,
          shareScope: updatedActive.shareScope,
          allowedCategories: updatedActive.allowedCategories,
          status: ShareStatuses.revoked,
          expiresAt: updatedActive.expiresAt,
          qrToken: updatedActive.qrToken,
          hasPin: updatedActive.hasPin,
          createdAt: updatedActive.createdAt,
        );
      }

      // Update in list
      final updatedList = state.sharesList.map((item) {
        if (item.id == shareId) {
          return item.copyWith(
            status: ShareStatuses.revoked,
            revokedAt: response.revokedAt,
          );
        }
        return item;
      }).toList();

      state = state.copyWith(
        isRevoking: false,
        lastRevokedResponse: response,
        activeCreatedShare: updatedActive,
        sharesList: updatedList,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isRevoking: false,
        revokeError: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isRevoking: false,
        revokeError: 'Failed to revoke doctor share: $e',
      );
      return false;
    }
  }

  /// Transient memory hygiene: clears the raw plaintext QR token and active grant from memory.
  void clearActiveQrToken() {
    state = state.copyWith(
      clearActiveQrToken: true,
      clearActiveCreatedShare: true,
    );
  }
}

/// Main Riverpod provider for patient share state and operations.
final patientShareProvider =
    NotifierProvider<PatientShareNotifier, PatientShareState>(
  PatientShareNotifier.new,
);
