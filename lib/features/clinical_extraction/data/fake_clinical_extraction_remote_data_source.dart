import 'package:arogyavani/core/network/api_exception.dart';

import '../models/clinical_extraction_model.dart';
import 'clinical_extraction_remote_data_source.dart';

/// In-memory fake remote data source for testing and offline/mock development.
class FakeClinicalExtractionRemoteDataSource implements ClinicalExtractionRemoteDataSource {
  final Map<String, ClinicalExtractionResponse> _store = {};

  ApiException? simulatedException;

  FakeClinicalExtractionRemoteDataSource({List<ClinicalExtractionResponse>? initialRecords}) {
    if (initialRecords != null) {
      for (final rec in initialRecords) {
        _store[rec.id] = rec;
      }
    }
  }

  /// Adds a record directly into the test fake store.
  void seedExtraction(ClinicalExtractionResponse extraction) {
    _store[extraction.id] = extraction;
  }

  /// Clears the fake store.
  void clear() {
    _store.clear();
    simulatedException = null;
  }

  @override
  Future<ClinicalExtractionResponse> extractClinicalHistory(
    String recordingId, {
    bool forceReextract = false,
  }) async {
    if (simulatedException != null) throw simulatedException!;

    // Check if an extraction for this recording already exists
    final existing = _store.values.cast<ClinicalExtractionResponse?>().firstWhere(
          (e) => e?.voiceRecordingId == recordingId,
          orElse: () => null,
        );

    if (existing != null && !forceReextract) {
      return existing;
    }

    final newId = 'ext-${DateTime.now().millisecondsSinceEpoch}';
    final extraction = ClinicalExtractionResponse(
      id: newId,
      patientId: 'mock-patient-id',
      voiceRecordingId: recordingId,
      extractionStatus: ExtractionStatuses.completed,
      reviewStatus: ReviewStatuses.unreviewed,
      providerName: 'gemini',
      modelName: 'gemini-2.0-flash',
      promptVersion: 'v1.0',
      isMock: true,
      extractedData: const ExtractedClinicalData(
        chiefComplaint: 'Persistent fever and productive cough for 4 days',
        symptoms: [
          SymptomEntry(
            symptom: 'Fever',
            onset: '4 days ago',
            severity: 'moderate (101 F)',
            notes: 'Spikes in the evening',
          ),
          SymptomEntry(
            symptom: 'Productive Cough',
            onset: '3 days ago',
            severity: 'mild',
            notes: 'Yellowish sputum',
          ),
        ],
        pastMedicalHistory: [
          PastConditionEntry(
            condition: 'Mild Asthma',
            onsetOrYear: '2019',
            notes: 'Uses inhaler as needed',
          ),
        ],
        currentMedications: [
          MedicationEntry(
            medicationName: 'Salbutamol Inhaler',
            dosage: '100 mcg',
            frequency: 'As needed',
            purpose: 'Asthma relief',
          ),
          MedicationEntry(
            medicationName: 'Paracetamol',
            dosage: '650 mg',
            frequency: 'TDS',
            purpose: 'Fever reduction',
          ),
        ],
        knownAllergies: [
          AllergyEntry(
            allergen: 'Amoxicillin',
            reaction: 'Mild skin rash',
            severity: 'mild',
          ),
        ],
        previousSurgeries: [
          SurgeryEntry(
            procedure: 'Appendectomy',
            approximateDate: '2016',
            notes: 'Laparoscopic, no complications',
          ),
        ],
        familyMedicalHistory: [
          FamilyHistoryEntry(
            relation: 'Father',
            condition: 'Type 2 Diabetes Mellitus',
            notes: 'Diagnosed at age 52',
          ),
        ],
        relevantLifestyle: [
          LifestyleEntry(
            category: 'Smoking',
            description: 'Non-smoker',
          ),
          LifestyleEntry(
            category: 'Diet',
            description: 'Vegetarian, adequate hydration',
          ),
        ],
        uncertaintiesOrContradictions: [
          'Patient mentioned mild throat irritation but denied difficulty swallowing.',
        ],
        additionalNotes: 'Patient advised to monitor temperature twice daily.',
      ),
      rawExtraction: {'mock_raw': true},
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _store[newId] = extraction;
    return extraction;
  }

  @override
  Future<ClinicalExtractionListResponse> listClinicalExtractions({
    int skip = 0,
    int limit = 50,
  }) async {
    if (simulatedException != null) throw simulatedException!;

    final all = _store.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final paginated = all.skip(skip).take(limit).toList();

    return ClinicalExtractionListResponse(
      items: paginated,
      total: all.length,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<ClinicalExtractionResponse> getClinicalExtraction(String extractionId) async {
    if (simulatedException != null) throw simulatedException!;

    final found = _store[extractionId];
    if (found == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'EXTRACTION_NOT_FOUND',
        message: 'Clinical extraction not found.',
      );
    }
    return found;
  }

  @override
  Future<ClinicalExtractionResponse> updateClinicalExtraction(
    String extractionId, {
    ExtractedClinicalData? extractedData,
    String? patientNotes,
  }) async {
    if (simulatedException != null) throw simulatedException!;

    final found = _store[extractionId];
    if (found == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'EXTRACTION_NOT_FOUND',
        message: 'Clinical extraction not found.',
      );
    }

    if (found.isConfirmed) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'EXTRACTION_ALREADY_CONFIRMED',
        message: 'Cannot update an already confirmed clinical extraction.',
      );
    }

    final updated = found.copyWith(
      extractedData: extractedData ?? found.extractedData,
      patientNotes: patientNotes ?? found.patientNotes,
      reviewStatus: ReviewStatuses.patientEdited,
      updatedAt: DateTime.now(),
    );

    _store[extractionId] = updated;
    return updated;
  }

  @override
  Future<ClinicalExtractionConfirmResponse> confirmClinicalExtraction(String extractionId) async {
    if (simulatedException != null) throw simulatedException!;

    final found = _store[extractionId];
    if (found == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'EXTRACTION_NOT_FOUND',
        message: 'Clinical extraction not found.',
      );
    }

    if (found.isConfirmed) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'EXTRACTION_ALREADY_CONFIRMED',
        message: 'Clinical extraction has already been confirmed.',
      );
    }

    if (!found.isCompleted) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'EXTRACTION_NOT_COMPLETED',
        message: 'Cannot confirm clinical extraction that is not completed.',
      );
    }

    final now = DateTime.now();
    final updated = found.copyWith(
      reviewStatus: ReviewStatuses.patientConfirmed,
      confirmedAt: now,
      updatedAt: now,
    );
    _store[extractionId] = updated;

    final stagedCount = found.extractedData?.totalItemsCount ?? 0;

    return ClinicalExtractionConfirmResponse(
      message: 'Clinical extraction confirmed and staged into medical history.',
      extractionId: extractionId,
      reviewStatus: ReviewStatuses.patientConfirmed,
      confirmedAt: now,
      stagedRecordsCount: stagedCount,
    );
  }
}
