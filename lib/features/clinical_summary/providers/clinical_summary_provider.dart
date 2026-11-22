import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';

import '../data/api_clinical_summary_remote_data_source.dart';
import '../data/clinical_summary_remote_data_source.dart';
import '../data/clinical_summary_repository.dart';
import '../data/fake_clinical_summary_remote_data_source.dart';
import '../models/clinical_summary_model.dart';

/// Provider for the clinical summary remote data source.
final clinicalSummaryRemoteDataSourceProvider =
    Provider<ClinicalSummaryRemoteDataSource>((ref) {
  if (ApiConfig.isMockAuthEnabled) {
    return FakeClinicalSummaryRemoteDataSource();
  }
  final apiClient = ref.watch(apiClientProvider);
  return ApiClinicalSummaryRemoteDataSource(apiClient: apiClient);
});

/// Provider for the clinical summary repository.
final clinicalSummaryRepositoryProvider =
    Provider<ClinicalSummaryRepository>((ref) {
  final remote = ref.watch(clinicalSummaryRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return ClinicalSummaryRepository(
    remoteDataSource: remote,
    authRepository: authRepo,
  );
});

/// Immutable state holding clinical summary generation, revisions, and draft edits.
@immutable
class ClinicalSummaryState {
  final ClinicalSummaryResponse? currentSummary;
  final List<ClinicalSummaryResponse> summaries;
  final bool isLoading;
  final bool isGenerating;
  final bool isUpdating;
  final bool isConfirming;
  final String? errorMessage;
  final String? updateError;
  final String? confirmError;
  final ClinicalSummaryConfirmResponse? confirmResult;

  // Local draft fields (allowing edits to be safely retained across failures)
  final String? draftChiefComplaint;
  final String? draftHpi;
  final String? draftSubjective;
  final String? draftObjective;
  final String? draftAssessment;
  final String? draftPlan;

  const ClinicalSummaryState({
    this.currentSummary,
    this.summaries = const [],
    this.isLoading = false,
    this.isGenerating = false,
    this.isUpdating = false,
    this.isConfirming = false,
    this.errorMessage,
    this.updateError,
    this.confirmError,
    this.confirmResult,
    this.draftChiefComplaint,
    this.draftHpi,
    this.draftSubjective,
    this.draftObjective,
    this.draftAssessment,
    this.draftPlan,
  });

  // Effective values falling back from draft to current saved summary
  String? get activeChiefComplaint => draftChiefComplaint ?? currentSummary?.chiefComplaint;
  String? get activeHpi => draftHpi ?? currentSummary?.historyOfPresentIllness;
  String? get activeSubjective => draftSubjective ?? currentSummary?.subjective;
  String? get activeObjective => draftObjective ?? currentSummary?.objective;
  String? get activeAssessment => draftAssessment ?? currentSummary?.assessment;
  String? get activePlan => draftPlan ?? currentSummary?.plan;

  /// Whether current local draft has edits differing from saved summary.
  bool get hasUnsavedChanges {
    final cur = currentSummary;
    if (cur == null) return false;
    if (draftChiefComplaint != null && draftChiefComplaint != cur.chiefComplaint) return true;
    if (draftHpi != null && draftHpi != cur.historyOfPresentIllness) return true;
    if (draftSubjective != null && draftSubjective != cur.subjective) return true;
    if (draftObjective != null && draftObjective != cur.objective) return true;
    if (draftAssessment != null && draftAssessment != cur.assessment) return true;
    if (draftPlan != null && draftPlan != cur.plan) return true;
    return false;
  }

  ClinicalSummaryState copyWith({
    ClinicalSummaryResponse? currentSummary,
    bool clearCurrentSummary = false,
    List<ClinicalSummaryResponse>? summaries,
    bool? isLoading,
    bool? isGenerating,
    bool? isUpdating,
    bool? isConfirming,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? updateError,
    bool clearUpdateError = false,
    String? confirmError,
    bool clearConfirmError = false,
    ClinicalSummaryConfirmResponse? confirmResult,
    bool clearConfirmResult = false,
    String? draftChiefComplaint,
    bool clearDraftChiefComplaint = false,
    String? draftHpi,
    bool clearDraftHpi = false,
    String? draftSubjective,
    bool clearDraftSubjective = false,
    String? draftObjective,
    bool clearDraftObjective = false,
    String? draftAssessment,
    bool clearDraftAssessment = false,
    String? draftPlan,
    bool clearDraftPlan = false,
  }) {
    return ClinicalSummaryState(
      currentSummary:
          clearCurrentSummary ? null : (currentSummary ?? this.currentSummary),
      summaries: summaries ?? this.summaries,
      isLoading: isLoading ?? this.isLoading,
      isGenerating: isGenerating ?? this.isGenerating,
      isUpdating: isUpdating ?? this.isUpdating,
      isConfirming: isConfirming ?? this.isConfirming,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      updateError: clearUpdateError ? null : (updateError ?? this.updateError),
      confirmError:
          clearConfirmError ? null : (confirmError ?? this.confirmError),
      confirmResult:
          clearConfirmResult ? null : (confirmResult ?? this.confirmResult),
      draftChiefComplaint: clearDraftChiefComplaint
          ? null
          : (draftChiefComplaint ?? this.draftChiefComplaint),
      draftHpi: clearDraftHpi ? null : (draftHpi ?? this.draftHpi),
      draftSubjective:
          clearDraftSubjective ? null : (draftSubjective ?? this.draftSubjective),
      draftObjective:
          clearDraftObjective ? null : (draftObjective ?? this.draftObjective),
      draftAssessment:
          clearDraftAssessment ? null : (draftAssessment ?? this.draftAssessment),
      draftPlan: clearDraftPlan ? null : (draftPlan ?? this.draftPlan),
    );
  }
}

/// Notifier managing clinical summary generation, viewing, editing, and confirmation.
class ClinicalSummaryNotifier extends Notifier<ClinicalSummaryState> {
  @override
  ClinicalSummaryState build() {
    return const ClinicalSummaryState();
  }

  ClinicalSummaryRepository get _repository =>
      ref.read(clinicalSummaryRepositoryProvider);

  /// Clears any transient error messages.
  void clearErrors() {
    state = state.copyWith(
      clearErrorMessage: true,
      clearUpdateError: true,
      clearConfirmError: true,
    );
  }

  /// Sets the currently active summary directly (e.g. for inspection or mock transitions).
  void setCurrentSummary(ClinicalSummaryResponse summary) {
    state = state.copyWith(
      currentSummary: summary,
      draftChiefComplaint: summary.chiefComplaint,
      draftHpi: summary.historyOfPresentIllness,
      draftSubjective: summary.subjective,
      draftObjective: summary.objective,
      draftAssessment: summary.assessment,
      draftPlan: summary.plan,
    );
  }

  /// Requests clinical summary generation from the backend using confirmed patient records.
  /// Prevents duplicate requests while a generation task is already in-flight.
  Future<ClinicalSummaryResponse?> generateSummary({
    String? consultationId,
    String? voiceRecordingId,
  }) async {
    if (state.isGenerating) return null;

    state = state.copyWith(
      isGenerating: true,
      clearErrorMessage: true,
      clearConfirmResult: true,
    );

    try {
      final result = await _repository.generateClinicalSummary(
        consultationId: consultationId,
        voiceRecordingId: voiceRecordingId,
      );

      state = state.copyWith(
        isGenerating: false,
        currentSummary: result,
        draftChiefComplaint: result.chiefComplaint,
        draftHpi: result.historyOfPresentIllness,
        draftSubjective: result.subjective,
        draftObjective: result.objective,
        draftAssessment: result.assessment,
        draftPlan: result.plan,
      );
      return result;
    } on ApiException catch (e) {
      String userFriendlyMessage = e.message;
      if (e.errorCode == 'NO_CONFIRMED_DATA' ||
          e.message.contains('confirmed') ||
          e.statusCode == 400 ||
          e.statusCode == 422) {
        userFriendlyMessage =
            'No confirmed medical history or clinical extractions were found. Please confirm your voice intake or health history before generating a summary.';
      }
      state = state.copyWith(
        isGenerating: false,
        errorMessage: userFriendlyMessage,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isGenerating: false,
        errorMessage: 'An unexpected error occurred while generating your clinical summary.',
      );
      return null;
    }
  }

  /// Loads an existing clinical summary by ID.
  Future<bool> loadSummary(String summaryId) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    try {
      final result = await _repository.getClinicalSummary(summaryId);
      state = state.copyWith(
        isLoading: false,
        currentSummary: result,
        draftChiefComplaint: result.chiefComplaint,
        draftHpi: result.historyOfPresentIllness,
        draftSubjective: result.subjective,
        draftObjective: result.objective,
        draftAssessment: result.assessment,
        draftPlan: result.plan,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load clinical summary details.',
      );
      return false;
    }
  }

  /// Lists all clinical summaries owned by the patient.
  Future<bool> listSummaries({int skip = 0, int limit = 50}) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    try {
      final result = await _repository.listClinicalSummaries(
        skip: skip,
        limit: limit,
      );
      state = state.copyWith(
        isLoading: false,
        summaries: result.items,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to retrieve clinical summaries list.',
      );
      return false;
    }
  }

  // ==========================================
  // Local Draft Mutation Methods
  // ==========================================

  void updateChiefComplaint(String? text) {
    state = state.copyWith(draftChiefComplaint: text);
  }

  void updateHpi(String? text) {
    state = state.copyWith(draftHpi: text);
  }

  void updateSubjective(String? text) {
    state = state.copyWith(draftSubjective: text);
  }

  void updateObjective(String? text) {
    state = state.copyWith(draftObjective: text);
  }

  void updateAssessment(String? text) {
    state = state.copyWith(draftAssessment: text);
  }

  void updatePlan(String? text) {
    state = state.copyWith(draftPlan: text);
  }

  /// Reverts all draft fields back to the current saved summary values.
  void resetDraft() {
    final cur = state.currentSummary;
    if (cur != null) {
      state = state.copyWith(
        draftChiefComplaint: cur.chiefComplaint,
        draftHpi: cur.historyOfPresentIllness,
        draftSubjective: cur.subjective,
        draftObjective: cur.objective,
        draftAssessment: cur.assessment,
        draftPlan: cur.plan,
        clearUpdateError: true,
      );
    }
  }

  // ==========================================
  // Remote Persistence & Confirmation
  // ==========================================

  /// Saves local draft edits via PATCH /api/v1/patient/clinical-summary/{summary_id}.
  /// Follows the backend revision model:
  /// - Sets previous summary to 'superseded'.
  /// - Returns a new revision linked via parent_summary_id.
  /// - If the update fails, local unsaved edits are strictly PRESERVED in state.
  Future<bool> saveDraft() async {
    final current = state.currentSummary;
    if (current == null || state.isUpdating) return false;

    if (!current.canEdit) {
      state = state.copyWith(
        updateError: 'Finalized or superseded summaries cannot be edited.',
      );
      return false;
    }

    state = state.copyWith(isUpdating: true, clearUpdateError: true);

    final updatePayload = ClinicalSummaryUpdate(
      chiefComplaint: state.draftChiefComplaint,
      historyOfPresentIllness: state.draftHpi,
      subjective: state.draftSubjective,
      objective: state.draftObjective,
      assessment: state.draftAssessment,
      plan: state.draftPlan,
    );

    try {
      final newRevision = await _repository.updateClinicalSummary(
        current.id,
        updatePayload,
      );

      // Backend returns the newly spawned revision
      state = state.copyWith(
        isUpdating: false,
        currentSummary: newRevision,
        draftChiefComplaint: newRevision.chiefComplaint,
        draftHpi: newRevision.historyOfPresentIllness,
        draftSubjective: newRevision.subjective,
        draftObjective: newRevision.objective,
        draftAssessment: newRevision.assessment,
        draftPlan: newRevision.plan,
      );
      return true;
    } on ApiException catch (e) {
      // Local edits in state.draft* are PRESERVED so patient never loses data
      state = state.copyWith(
        isUpdating: false,
        updateError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isUpdating: false,
        updateError: 'Failed to save edits. Your modifications have been preserved locally.',
      );
      return false;
    }
  }

  /// Explicitly confirms the clinical summary via POST /api/v1/patient/clinical-summary/{id}/confirm.
  /// Finalizes the summary state to 'finalized'.
  /// Note: Clinical summary confirmation does NOT modify confirmed medical history.
  Future<ClinicalSummaryConfirmResponse?> confirmSummary(String summaryId) async {
    if (state.isConfirming) return null;

    final current = state.currentSummary;
    if (current != null && !current.canConfirm) {
      state = state.copyWith(
        confirmError: 'This summary has already been finalized or superseded.',
      );
      return null;
    }

    state = state.copyWith(isConfirming: true, clearConfirmError: true);

    try {
      final result = await _repository.confirmClinicalSummary(summaryId);

      // Update state with finalized status
      if (current != null && current.id == summaryId) {
        state = state.copyWith(
          currentSummary: current.copyWith(
            summaryState: SummaryStates.finalized,
          ),
        );
      }

      state = state.copyWith(
        isConfirming: false,
        confirmResult: result,
      );
      return result;
    } on ApiException catch (e) {
      state = state.copyWith(
        isConfirming: false,
        confirmError: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isConfirming: false,
        confirmError: 'Failed to confirm clinical summary.',
      );
      return null;
    }
  }
}

final clinicalSummaryProvider =
    NotifierProvider<ClinicalSummaryNotifier, ClinicalSummaryState>(() {
  return ClinicalSummaryNotifier();
});

/// Conforming alias for notifier provider naming conventions.
final clinicalSummaryNotifierProvider = clinicalSummaryProvider;
