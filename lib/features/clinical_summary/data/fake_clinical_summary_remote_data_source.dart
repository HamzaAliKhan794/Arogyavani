import 'package:arogyavani/core/network/api_exception.dart';

import '../models/clinical_summary_model.dart';
import 'clinical_summary_remote_data_source.dart';

/// In-memory fake remote data source for testing and mock mode development.
class FakeClinicalSummaryRemoteDataSource implements ClinicalSummaryRemoteDataSource {
  final Map<String, ClinicalSummaryResponse> _store = {};

  ApiException? simulatedException;

  FakeClinicalSummaryRemoteDataSource({List<ClinicalSummaryResponse>? initialRecords}) {
    if (initialRecords != null) {
      for (final rec in initialRecords) {
        _store[rec.id] = rec;
      }
    }
  }

  /// Adds a record directly into the test fake store.
  void seedSummary(ClinicalSummaryResponse summary) {
    _store[summary.id] = summary;
  }

  /// Clears the fake store.
  void clear() {
    _store.clear();
    simulatedException = null;
  }

  @override
  Future<ClinicalSummaryResponse> generateClinicalSummary({
    String? consultationId,
    String? voiceRecordingId,
  }) async {
    if (simulatedException != null) throw simulatedException!;

    final newId = 'sum-${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    final summary = ClinicalSummaryResponse(
      id: newId,
      patientId: 'mock-patient-id',
      consultationId: consultationId,
      voiceRecordingId: voiceRecordingId,
      parentSummaryId: null,
      summaryType: SummaryTypes.patientLaymanSummary,
      summaryState: SummaryStates.aiDraft,
      chiefComplaint: 'Persistent fever and cough lasting 4 days',
      historyOfPresentIllness:
          'Patient reports sudden onset of moderate fever accompanied by productive cough with yellowish sputum starting 4 days ago. Rest and paracetamol provided mild transient relief.',
      subjective:
          'Known mild bronchial asthma managed with occasional inhaler. No other major chronic diseases reported. Non-smoker.',
      objective:
          'Vital signs and physical parameters within normal limits during intake. No acute respiratory distress noted on recording.',
      assessment:
          'Suspected upper/lower respiratory tract infection in a patient with background mild bronchial asthma. No red flags identified.',
      plan:
          '1. Advised clinical consultation with physician for chest auscultation.\n2. Maintain hydration and monitor temperature twice daily.\n3. Continue prescribed asthma inhaler as needed.',
      structuredSymptoms: const [
        {'symptom': 'Fever', 'severity': 'moderate', 'onset': '4 days ago'},
        {'symptom': 'Cough', 'severity': 'mild', 'onset': '3 days ago'},
      ],
      suggestedDiagnoses: const [],
      flaggedRedFlags: const [],
      aiModelName: 'mock-clinical-summary-ai',
      aiModelVersion: '1.0',
      promptTemplateVersion: 'v1.0',
      isMock: true,
      isReviewedByDoctor: false,
      createdAt: now,
      updatedAt: now,
    );

    _store[newId] = summary;
    return summary;
  }

  @override
  Future<ClinicalSummaryListResponse> listClinicalSummaries({
    int skip = 0,
    int limit = 50,
  }) async {
    if (simulatedException != null) throw simulatedException!;

    final all = _store.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final paginated = all.skip(skip).take(limit).toList();

    return ClinicalSummaryListResponse(
      items: paginated,
      total: all.length,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<ClinicalSummaryResponse> getClinicalSummary(String summaryId) async {
    if (simulatedException != null) throw simulatedException!;

    final found = _store[summaryId];
    if (found == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SUMMARY_NOT_FOUND',
        message: 'Clinical summary not found or does not belong to the patient.',
      );
    }
    return found;
  }

  @override
  Future<ClinicalSummaryResponse> updateClinicalSummary(
    String summaryId,
    ClinicalSummaryUpdate update,
  ) async {
    if (simulatedException != null) throw simulatedException!;

    final original = _store[summaryId];
    if (original == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SUMMARY_NOT_FOUND',
        message: 'Clinical summary not found or does not belong to the patient.',
      );
    }

    if (original.summaryState == SummaryStates.finalized) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'SUMMARY_ALREADY_CONFIRMED',
        message: 'This clinical summary has already been confirmed and cannot be edited.',
      );
    }

    final now = DateTime.now();
    final newId = 'sum-rev-${now.millisecondsSinceEpoch}';

    // Mark original as superseded
    _store[summaryId] = original.copyWith(
      summaryState: SummaryStates.superseded,
      updatedAt: now,
    );

    // Create new revision linked via parentSummaryId
    final revision = ClinicalSummaryResponse(
      id: newId,
      patientId: original.patientId,
      consultationId: original.consultationId,
      voiceRecordingId: original.voiceRecordingId,
      parentSummaryId: original.id,
      summaryType: original.summaryType,
      summaryState: SummaryStates.aiDraft,
      chiefComplaint: update.chiefComplaint ?? original.chiefComplaint,
      historyOfPresentIllness:
          update.historyOfPresentIllness ?? original.historyOfPresentIllness,
      subjective: update.subjective ?? original.subjective,
      objective: update.objective ?? original.objective,
      assessment: update.assessment ?? original.assessment,
      plan: update.plan ?? original.plan,
      structuredSymptoms: update.structuredSymptoms ?? original.structuredSymptoms,
      suggestedDiagnoses: original.suggestedDiagnoses,
      flaggedRedFlags: original.flaggedRedFlags,
      aiModelName: original.aiModelName,
      aiModelVersion: original.aiModelVersion,
      promptTemplateVersion: original.promptTemplateVersion,
      isMock: original.isMock,
      isReviewedByDoctor: false,
      createdAt: now,
      updatedAt: now,
    );

    _store[newId] = revision;
    return revision;
  }

  @override
  Future<ClinicalSummaryConfirmResponse> confirmClinicalSummary(String summaryId) async {
    if (simulatedException != null) throw simulatedException!;

    final found = _store[summaryId];
    if (found == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SUMMARY_NOT_FOUND',
        message: 'Clinical summary not found or does not belong to the patient.',
      );
    }

    if (found.summaryState == SummaryStates.finalized) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'SUMMARY_ALREADY_CONFIRMED',
        message: 'This clinical summary has already been confirmed.',
      );
    }

    if (found.summaryState == SummaryStates.superseded) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'SUMMARY_SUPERSEDED',
        message: 'This clinical summary has been superseded by a newer revision and cannot be confirmed.',
      );
    }

    final now = DateTime.now();
    _store[summaryId] = found.copyWith(
      summaryState: SummaryStates.finalized,
      updatedAt: now,
    );

    return ClinicalSummaryConfirmResponse(
      message: 'Clinical summary confirmed successfully',
      summaryId: summaryId,
      summaryState: SummaryStates.finalized,
      confirmedAt: now,
    );
  }
}
