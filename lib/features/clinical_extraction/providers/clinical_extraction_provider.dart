import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import 'package:arogyavani/features/profile/providers/profile_provider.dart';

import '../data/api_clinical_extraction_remote_data_source.dart';
import '../data/clinical_extraction_remote_data_source.dart';
import '../data/clinical_extraction_repository.dart';
import '../data/fake_clinical_extraction_remote_data_source.dart';
import '../models/clinical_extraction_model.dart';

/// Provider for the remote data source.
final clinicalExtractionRemoteDataSourceProvider =
    Provider<ClinicalExtractionRemoteDataSource>((ref) {
  if (ApiConfig.isMockAuthEnabled) {
    return FakeClinicalExtractionRemoteDataSource();
  }
  final apiClient = ref.watch(apiClientProvider);
  return ApiClinicalExtractionRemoteDataSource(apiClient: apiClient);
});

/// Provider for the clinical extraction repository.
final clinicalExtractionRepositoryProvider =
    Provider<ClinicalExtractionRepository>((ref) {
  final remote = ref.watch(clinicalExtractionRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return ClinicalExtractionRepository(
    remoteDataSource: remote,
    authRepository: authRepo,
  );
});

/// Immutable state for clinical extraction workflows.
@immutable
class ClinicalExtractionState {
  final ClinicalExtractionResponse? currentExtraction;
  final List<ClinicalExtractionResponse> extractions;
  final bool isLoading;
  final bool isExtracting;
  final bool isUpdating;
  final bool isConfirming;
  final String? errorMessage;
  final String? updateError;
  final String? confirmError;
  final ClinicalExtractionConfirmResponse? confirmResult;
  final ExtractedClinicalData? draftData;
  final String? draftPatientNotes;

  const ClinicalExtractionState({
    this.currentExtraction,
    this.extractions = const [],
    this.isLoading = false,
    this.isExtracting = false,
    this.isUpdating = false,
    this.isConfirming = false,
    this.errorMessage,
    this.updateError,
    this.confirmError,
    this.confirmResult,
    this.draftData,
    this.draftPatientNotes,
  });

  /// The active clinical data to display (draft if available, fallback to extraction).
  ExtractedClinicalData get activeData =>
      draftData ?? currentExtraction?.extractedData ?? ExtractedClinicalData.empty();

  /// Whether current draft edits differ from the saved extraction.
  bool get hasUnsavedChanges {
    if (currentExtraction == null || draftData == null) return false;
    final savedData = currentExtraction!.extractedData ?? ExtractedClinicalData.empty();
    final savedNotes = currentExtraction!.patientNotes ?? '';
    final curNotes = draftPatientNotes ?? '';
    return draftData != savedData || curNotes != savedNotes;
  }

  ClinicalExtractionState copyWith({
    ClinicalExtractionResponse? currentExtraction,
    bool clearCurrentExtraction = false,
    List<ClinicalExtractionResponse>? extractions,
    bool? isLoading,
    bool? isExtracting,
    bool? isUpdating,
    bool? isConfirming,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? updateError,
    bool clearUpdateError = false,
    String? confirmError,
    bool clearConfirmError = false,
    ClinicalExtractionConfirmResponse? confirmResult,
    bool clearConfirmResult = false,
    ExtractedClinicalData? draftData,
    bool clearDraftData = false,
    String? draftPatientNotes,
    bool clearDraftNotes = false,
  }) {
    return ClinicalExtractionState(
      currentExtraction: clearCurrentExtraction
          ? null
          : (currentExtraction ?? this.currentExtraction),
      extractions: extractions ?? this.extractions,
      isLoading: isLoading ?? this.isLoading,
      isExtracting: isExtracting ?? this.isExtracting,
      isUpdating: isUpdating ?? this.isUpdating,
      isConfirming: isConfirming ?? this.isConfirming,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      updateError: clearUpdateError ? null : (updateError ?? this.updateError),
      confirmError:
          clearConfirmError ? null : (confirmError ?? this.confirmError),
      confirmResult: clearConfirmResult
          ? null
          : (confirmResult ?? this.confirmResult),
      draftData: clearDraftData ? null : (draftData ?? this.draftData),
      draftPatientNotes:
          clearDraftNotes ? null : (draftPatientNotes ?? this.draftPatientNotes),
    );
  }
}

/// Notifier managing clinical extraction operations and draft state.
class ClinicalExtractionNotifier extends Notifier<ClinicalExtractionState> {
  @override
  ClinicalExtractionState build() {
    return const ClinicalExtractionState();
  }

  ClinicalExtractionRepository get _repository =>
      ref.read(clinicalExtractionRepositoryProvider);

  /// Clears any transient error messages.
  void clearErrors() {
    state = state.copyWith(
      clearErrorMessage: true,
      clearUpdateError: true,
      clearConfirmError: true,
    );
  }

  /// Triggers AI clinical history extraction from a completed voice recording.
  /// Prevents concurrent duplicate submissions while an extraction request is in flight.
  Future<ClinicalExtractionResponse?> extractClinicalHistory(
    String recordingId, {
    bool force = false,
  }) async {
    if (state.isExtracting) return null;

    state = state.copyWith(
      isExtracting: true,
      clearErrorMessage: true,
      clearConfirmResult: true,
    );

    try {
      final result = await _repository.extractClinicalHistory(
        recordingId,
        forceReextract: force,
      );

      state = state.copyWith(
        isExtracting: false,
        currentExtraction: result,
        draftData: result.extractedData ?? ExtractedClinicalData.empty(),
        draftPatientNotes: result.patientNotes,
      );
      return result;
    } on ApiException catch (e) {
      state = state.copyWith(
        isExtracting: false,
        errorMessage: e.message,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isExtracting: false,
        errorMessage: 'An unexpected error occurred during clinical extraction.',
      );
      return null;
    }
  }

  /// Loads extraction detail by ID.
  Future<bool> loadExtraction(String extractionId) async {
    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
    );

    try {
      final result = await _repository.getClinicalExtraction(extractionId);
      state = state.copyWith(
        isLoading: false,
        currentExtraction: result,
        draftData: result.extractedData ?? ExtractedClinicalData.empty(),
        draftPatientNotes: result.patientNotes,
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
        errorMessage: 'Failed to load clinical extraction details.',
      );
      return false;
    }
  }

  /// Lists clinical extractions for the authenticated patient.
  Future<bool> listExtractions({int skip = 0, int limit = 50}) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    try {
      final result = await _repository.listClinicalExtractions(
        skip: skip,
        limit: limit,
      );
      state = state.copyWith(
        isLoading: false,
        extractions: result.items,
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
        errorMessage: 'Failed to retrieve clinical extractions list.',
      );
      return false;
    }
  }

  // ==========================================
  // Local Draft Mutation Methods
  // (Preserve patient edits locally)
  // ==========================================

  void setDraftData(ExtractedClinicalData data, {String? notes}) {
    state = state.copyWith(
      draftData: data,
      draftPatientNotes: notes ?? state.draftPatientNotes,
    );
  }

  void updateChiefComplaint(String? complaint) {
    final current = state.activeData;
    state = state.copyWith(
      draftData: current.copyWith(chiefComplaint: complaint),
    );
  }

  void updatePatientNotes(String? notes) {
    state = state.copyWith(draftPatientNotes: notes);
  }

  // Symptoms
  void addSymptom(SymptomEntry entry) {
    final current = state.activeData;
    final updated = List<SymptomEntry>.from(current.symptoms)..add(entry);
    state = state.copyWith(draftData: current.copyWith(symptoms: updated));
  }

  void updateSymptom(int index, SymptomEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.symptoms.length) return;
    final updated = List<SymptomEntry>.from(current.symptoms)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(symptoms: updated));
  }

  void removeSymptom(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.symptoms.length) return;
    final updated = List<SymptomEntry>.from(current.symptoms)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(symptoms: updated));
  }

  // Past Medical History
  void addPastCondition(PastConditionEntry entry) {
    final current = state.activeData;
    final updated = List<PastConditionEntry>.from(current.pastMedicalHistory)..add(entry);
    state = state.copyWith(draftData: current.copyWith(pastMedicalHistory: updated));
  }

  void updatePastCondition(int index, PastConditionEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.pastMedicalHistory.length) return;
    final updated = List<PastConditionEntry>.from(current.pastMedicalHistory)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(pastMedicalHistory: updated));
  }

  void removePastCondition(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.pastMedicalHistory.length) return;
    final updated = List<PastConditionEntry>.from(current.pastMedicalHistory)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(pastMedicalHistory: updated));
  }

  // Medications
  void addMedication(MedicationEntry entry) {
    final current = state.activeData;
    final updated = List<MedicationEntry>.from(current.currentMedications)..add(entry);
    state = state.copyWith(draftData: current.copyWith(currentMedications: updated));
  }

  void updateMedication(int index, MedicationEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.currentMedications.length) return;
    final updated = List<MedicationEntry>.from(current.currentMedications)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(currentMedications: updated));
  }

  void removeMedication(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.currentMedications.length) return;
    final updated = List<MedicationEntry>.from(current.currentMedications)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(currentMedications: updated));
  }

  // Allergies
  void addAllergy(AllergyEntry entry) {
    final current = state.activeData;
    final updated = List<AllergyEntry>.from(current.knownAllergies)..add(entry);
    state = state.copyWith(draftData: current.copyWith(knownAllergies: updated));
  }

  void updateAllergy(int index, AllergyEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.knownAllergies.length) return;
    final updated = List<AllergyEntry>.from(current.knownAllergies)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(knownAllergies: updated));
  }

  void removeAllergy(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.knownAllergies.length) return;
    final updated = List<AllergyEntry>.from(current.knownAllergies)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(knownAllergies: updated));
  }

  // Surgeries
  void addSurgery(SurgeryEntry entry) {
    final current = state.activeData;
    final updated = List<SurgeryEntry>.from(current.previousSurgeries)..add(entry);
    state = state.copyWith(draftData: current.copyWith(previousSurgeries: updated));
  }

  void updateSurgery(int index, SurgeryEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.previousSurgeries.length) return;
    final updated = List<SurgeryEntry>.from(current.previousSurgeries)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(previousSurgeries: updated));
  }

  void removeSurgery(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.previousSurgeries.length) return;
    final updated = List<SurgeryEntry>.from(current.previousSurgeries)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(previousSurgeries: updated));
  }

  // Family History
  void addFamilyHistory(FamilyHistoryEntry entry) {
    final current = state.activeData;
    final updated = List<FamilyHistoryEntry>.from(current.familyMedicalHistory)..add(entry);
    state = state.copyWith(draftData: current.copyWith(familyMedicalHistory: updated));
  }

  void updateFamilyHistory(int index, FamilyHistoryEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.familyMedicalHistory.length) return;
    final updated = List<FamilyHistoryEntry>.from(current.familyMedicalHistory)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(familyMedicalHistory: updated));
  }

  void removeFamilyHistory(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.familyMedicalHistory.length) return;
    final updated = List<FamilyHistoryEntry>.from(current.familyMedicalHistory)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(familyMedicalHistory: updated));
  }

  // Lifestyle
  void addLifestyle(LifestyleEntry entry) {
    final current = state.activeData;
    final updated = List<LifestyleEntry>.from(current.relevantLifestyle)..add(entry);
    state = state.copyWith(draftData: current.copyWith(relevantLifestyle: updated));
  }

  void updateLifestyle(int index, LifestyleEntry entry) {
    final current = state.activeData;
    if (index < 0 || index >= current.relevantLifestyle.length) return;
    final updated = List<LifestyleEntry>.from(current.relevantLifestyle)..[index] = entry;
    state = state.copyWith(draftData: current.copyWith(relevantLifestyle: updated));
  }

  void removeLifestyle(int index) {
    final current = state.activeData;
    if (index < 0 || index >= current.relevantLifestyle.length) return;
    final updated = List<LifestyleEntry>.from(current.relevantLifestyle)..removeAt(index);
    state = state.copyWith(draftData: current.copyWith(relevantLifestyle: updated));
  }

  /// Resets the local draft back to the last saved extraction values.
  void resetDraft() {
    final extraction = state.currentExtraction;
    if (extraction != null) {
      state = state.copyWith(
        draftData: extraction.extractedData ?? ExtractedClinicalData.empty(),
        draftPatientNotes: extraction.patientNotes,
        clearUpdateError: true,
      );
    }
  }

  // ==========================================
  // Remote Persistence & Confirmation
  // ==========================================

  /// Saves local draft edits to the FastAPI backend via PATCH.
  /// If the request fails, local edits are preserved in [state.draftData] and not discarded.
  Future<bool> saveDraft() async {
    final extraction = state.currentExtraction;
    if (extraction == null || state.isUpdating) return false;

    state = state.copyWith(isUpdating: true, clearUpdateError: true);

    try {
      final updated = await _repository.updateClinicalExtraction(
        extraction.id,
        extractedData: state.draftData,
        patientNotes: state.draftPatientNotes,
      );

      state = state.copyWith(
        isUpdating: false,
        currentExtraction: updated,
        draftData: updated.extractedData,
        draftPatientNotes: updated.patientNotes,
      );
      return true;
    } on ApiException catch (e) {
      // Local edits are strictly PRESERVED in state.draftData so patient does not lose work
      state = state.copyWith(
        isUpdating: false,
        updateError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isUpdating: false,
        updateError: 'Failed to save changes. Your edits have been preserved locally.',
      );
      return false;
    }
  }

  /// Explicitly confirms the clinical extraction.
  ///
  /// CRITICAL SAFETY GUARANTEES:
  /// 1. Only executed on explicit patient action.
  /// 2. Staged records do not overwrite existing confirmed medical history records.
  /// 3. Refreshes the confirmed medical history in [ProfileNotifier].
  Future<ClinicalExtractionConfirmResponse?> confirmExtraction(String extractionId) async {
    if (state.isConfirming) return null;

    state = state.copyWith(isConfirming: true, clearConfirmError: true);

    try {
      final result = await _repository.confirmClinicalExtraction(extractionId);

      // Reflect confirmed review status onto the current extraction
      final cur = state.currentExtraction;
      if (cur != null && cur.id == extractionId) {
        state = state.copyWith(
          currentExtraction: cur.copyWith(
            reviewStatus: ReviewStatuses.patientConfirmed,
            confirmedAt: result.confirmedAt,
          ),
        );
      }

      // Refresh the patient's verified medical history in ProfileNotifier
      await ref.read(profileNotifierProvider.notifier).loadMedicalHistory();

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
        confirmError: 'Failed to confirm clinical extraction.',
      );
      return null;
    }
  }
}

final clinicalExtractionProvider =
    NotifierProvider<ClinicalExtractionNotifier, ClinicalExtractionState>(() {
  return ClinicalExtractionNotifier();
});

/// Conforming alias for notifier provider naming conventions.
final clinicalExtractionNotifierProvider = clinicalExtractionProvider;
