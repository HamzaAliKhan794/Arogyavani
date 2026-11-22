import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import 'package:arogyavani/features/auth/models/auth_user_model.dart';
import 'package:arogyavani/features/clinical_extraction/data/api_clinical_extraction_remote_data_source.dart';
import 'package:arogyavani/features/clinical_extraction/data/clinical_extraction_repository.dart';
import 'package:arogyavani/features/clinical_extraction/data/fake_clinical_extraction_remote_data_source.dart';
import 'package:arogyavani/features/clinical_extraction/models/clinical_extraction_model.dart';
import 'package:arogyavani/features/clinical_extraction/providers/clinical_extraction_provider.dart';
import 'package:arogyavani/features/clinical_extraction/views/clinical_extraction_review_screen.dart';
import 'package:arogyavani/features/profile/data/fake_patient_remote_data_source.dart';
import 'package:arogyavani/features/profile/providers/profile_provider.dart';

// ---------------------------------------------------------------------------
// Test Doubles & Helpers
// ---------------------------------------------------------------------------

class _StaticTokenProvider implements AuthTokenProvider {
  final String? token;
  const _StaticTokenProvider(this.token);

  @override
  Future<String?> getAccessToken() async => token;
}

class _MockHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _MockHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

class _StubAuthRepository implements AuthRepository {
  final Future<AuthUserModel?> Function()? onRestoreSession;

  _StubAuthRepository({this.onRestoreSession});

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #restoreSession) {
      if (onRestoreSession != null) return onRestoreSession!();
      return Future.value(null);
    }
    return super.noSuchMethod(invocation);
  }
}

// ---------------------------------------------------------------------------
// Mock Extraction JSON Fixtures
// ---------------------------------------------------------------------------

final Map<String, dynamic> _mockExtractionJson = {
  'id': 'ext-test-101',
  'patient_id': 'pat-uuid-001',
  'voice_recording_id': 'rec-uuid-888',
  'extraction_status': 'completed',
  'review_status': 'unreviewed',
  'provider_name': 'gemini',
  'model_name': 'gemini-2.0-flash',
  'prompt_version': 'v1.0',
  'is_mock': false,
  'extracted_data': {
    'chief_complaint': 'High fever and productive cough for 4 days',
    'symptoms': [
      {
        'symptom': 'High Fever',
        'onset': '4 days ago',
        'duration': '4 days',
        'frequency': 'constant',
        'severity': 'moderate',
        'notes': 'Recorded 101.5 F',
      },
      {
        'symptom': 'Productive Cough',
        'onset': '3 days ago',
        'duration': '3 days',
        'frequency': 'frequent',
        'severity': 'mild',
        'notes': 'Yellow sputum',
      },
    ],
    'past_medical_history': [
      {
        'condition': 'Mild Bronchial Asthma',
        'onset_or_year': '2019',
        'notes': 'Inhaler as required',
      },
    ],
    'current_medications': [
      {
        'medication_name': 'Paracetamol',
        'dosage': '650 mg',
        'frequency': 'TDS',
        'purpose': 'Fever reduction',
      },
    ],
    'known_allergies': [
      {
        'allergen': 'Amoxicillin',
        'reaction': 'Skin rash and hives',
        'severity': 'moderate',
      },
    ],
    'previous_surgeries': [
      {
        'procedure': 'Appendectomy',
        'approximate_date': '2017',
        'notes': 'Laparoscopic',
      },
    ],
    'family_medical_history': [
      {
        'relation': 'Father',
        'condition': 'Hypertension',
        'notes': 'Controlled on medication',
      },
    ],
    'relevant_lifestyle': [
      {
        'category': 'Smoking',
        'description': 'Non-smoker',
      },
    ],
    'uncertainties_or_contradictions': [
      'Patient mentioned throat irritation but denied dysphagia.',
    ],
    'additional_notes': 'Advised hydration and rest.',
  },
  'raw_extraction': {'raw': 'mock'},
  'patient_notes': null,
  'uncertainties_or_contradictions': [
    'Patient mentioned throat irritation but denied dysphagia.',
  ],
  'error_message': null,
  'confirmed_at': null,
  'created_at': '2026-11-22T10:00:00.000Z',
  'updated_at': '2026-11-22T10:05:00.000Z',
};

final Map<String, dynamic> _mockConfirmJson = {
  'message': 'Clinical extraction confirmed and staged into medical history.',
  'extraction_id': 'ext-test-101',
  'review_status': 'patient_confirmed',
  'confirmed_at': '2026-11-22T11:00:00.000Z',
  'staged_records_count': 7,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Clinical Extraction Domain Models', () {
    test('SymptomEntry serialization & copyWith', () {
      final entry = SymptomEntry.fromJson({
        'symptom': 'Headache',
        'onset': 'Yesterday',
        'severity': 'Mild',
      });

      expect(entry.symptom, 'Headache');
      expect(entry.onset, 'Yesterday');
      expect(entry.severity, 'Mild');
      expect(entry.duration, isNull);

      final json = entry.toJson();
      expect(json['symptom'], 'Headache');
      expect(json['onset'], 'Yesterday');
      expect(json['severity'], 'Mild');
      expect(json.containsKey('duration'), isFalse);

      final modified = entry.copyWith(severity: 'Severe');
      expect(modified.severity, 'Severe');
      expect(modified.symptom, 'Headache');
    });

    test('MedicationEntry serialization & copyWith', () {
      final med = MedicationEntry.fromJson({
        'medication_name': 'Metformin',
        'dosage': '500 mg',
        'frequency': 'BD',
        'purpose': 'Type 2 Diabetes',
      });

      expect(med.medicationName, 'Metformin');
      expect(med.dosage, '500 mg');
      expect(med.frequency, 'BD');
      expect(med.purpose, 'Type 2 Diabetes');

      final json = med.toJson();
      expect(json['medication_name'], 'Metformin');
      expect(json['dosage'], '500 mg');

      final copy = med.copyWith(dosage: '1000 mg');
      expect(copy.dosage, '1000 mg');
    });

    test('AllergyEntry & PastConditionEntry serialization', () {
      final allergy = AllergyEntry.fromJson({
        'allergen': 'Penicillin',
        'reaction': 'Anaphylaxis',
        'severity': 'severe',
      });
      expect(allergy.allergen, 'Penicillin');
      expect(allergy.reaction, 'Anaphylaxis');
      expect(allergy.severity, 'severe');

      final condition = PastConditionEntry.fromJson({
        'condition': 'Hypertension',
        'onset_or_year': '2020',
      });
      expect(condition.condition, 'Hypertension');
      expect(condition.onsetOrYear, '2020');
      expect(condition.notes, isNull);
    });

    test('SurgeryEntry, FamilyHistoryEntry & LifestyleEntry serialization', () {
      final surgery = SurgeryEntry.fromJson({
        'procedure': 'Hernia Repair',
        'approximate_date': '2018',
        'notes': 'Open repair',
      });
      expect(surgery.procedure, 'Hernia Repair');
      expect(surgery.approximateDate, '2018');

      final family = FamilyHistoryEntry.fromJson({
        'relation': 'Mother',
        'condition': 'Hypothyroidism',
      });
      expect(family.relation, 'Mother');
      expect(family.condition, 'Hypothyroidism');

      final lifestyle = LifestyleEntry.fromJson({
        'category': 'Exercise',
        'description': '30 min brisk walk 5 days a week',
      });
      expect(lifestyle.category, 'Exercise');
      expect(lifestyle.description, '30 min brisk walk 5 days a week');
    });

    test('ExtractedClinicalData empty, counts, and serialization', () {
      final empty = ExtractedClinicalData.empty();
      expect(empty.totalItemsCount, 0);
      expect(empty.symptoms, isEmpty);

      final data = ExtractedClinicalData.fromJson(
        _mockExtractionJson['extracted_data'] as Map<String, dynamic>,
      );
      expect(data.chiefComplaint, 'High fever and productive cough for 4 days');
      expect(data.symptoms.length, 2);
      expect(data.pastMedicalHistory.length, 1);
      expect(data.currentMedications.length, 1);
      expect(data.knownAllergies.length, 1);
      expect(data.previousSurgeries.length, 1);
      expect(data.familyMedicalHistory.length, 1);
      expect(data.relevantLifestyle.length, 1);
      expect(data.totalItemsCount, 8);
      expect(data.uncertaintiesOrContradictions.length, 1);

      final json = data.toJson();
      expect(json['chief_complaint'], data.chiefComplaint);
      expect((json['symptoms'] as List).length, 2);
    });

    test('ClinicalExtractionResponse parsing and helper getters', () {
      final resp = ClinicalExtractionResponse.fromJson(_mockExtractionJson);
      expect(resp.id, 'ext-test-101');
      expect(resp.isCompleted, isTrue);
      expect(resp.isProcessing, isFalse);
      expect(resp.isUnreviewed, isTrue);
      expect(resp.isConfirmed, isFalse);
      expect(resp.canEdit, isTrue);
      expect(resp.canConfirm, isTrue);

      final confirmedResp = resp.copyWith(
        reviewStatus: ReviewStatuses.patientConfirmed,
        confirmedAt: DateTime.parse('2026-11-22T11:00:00.000Z'),
      );
      expect(confirmedResp.isConfirmed, isTrue);
      expect(confirmedResp.canEdit, isFalse);
      expect(confirmedResp.canConfirm, isFalse);
    });

    test('ClinicalExtractionConfirmResponse parsing', () {
      final confirm = ClinicalExtractionConfirmResponse.fromJson(_mockConfirmJson);
      expect(confirm.extractionId, 'ext-test-101');
      expect(confirm.reviewStatus, ReviewStatuses.patientConfirmed);
      expect(confirm.stagedRecordsCount, 7);
    });
  });

  group('ApiClinicalExtractionRemoteDataSource Contract Tests', () {
    test('extractClinicalHistory sends Bearer token & force_reextract flag', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(_mockExtractionJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('test-token-jwt-999'),
      );
      final dataSource = ApiClinicalExtractionRemoteDataSource(apiClient: apiClient);

      final result = await dataSource.extractClinicalHistory(
        'rec-uuid-888',
        forceReextract: true,
      );

      expect(result.id, 'ext-test-101');
      expect(capturedOptions, isNotNull);
      expect(
        capturedOptions!.path,
        '/api/v1/patient/voice-recordings/rec-uuid-888/extract-history',
      );
      expect(capturedOptions!.method, 'POST');
      expect(
        capturedOptions!.headers['Authorization'],
        'Bearer test-token-jwt-999',
      );
      expect(capturedOptions!.data, {'force_reextract': true});
    });

    test('listClinicalExtractions passes pagination parameters', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({
            'items': [_mockExtractionJson],
            'total': 1,
            'skip': 10,
            'limit': 20,
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-abc'),
      );
      final dataSource = ApiClinicalExtractionRemoteDataSource(apiClient: apiClient);

      final list = await dataSource.listClinicalExtractions(skip: 10, limit: 20);

      expect(list.items.length, 1);
      expect(list.total, 1);
      expect(list.skip, 10);
      expect(list.limit, 20);
      expect(capturedOptions!.queryParameters['skip'], 10);
      expect(capturedOptions!.queryParameters['limit'], 20);
    });

    test('updateClinicalExtraction sends PATCH with ExtractedClinicalData and notes', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        final updatedJson = Map<String, dynamic>.from(_mockExtractionJson);
        updatedJson['review_status'] = 'patient_edited';
        updatedJson['patient_notes'] = 'I also felt nauseous yesterday morning.';
        return ResponseBody.fromString(
          jsonEncode(updatedJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-abc'),
      );
      final dataSource = ApiClinicalExtractionRemoteDataSource(apiClient: apiClient);

      final updateData = ExtractedClinicalData.fromJson(
        _mockExtractionJson['extracted_data'] as Map<String, dynamic>,
      );

      final updated = await dataSource.updateClinicalExtraction(
        'ext-test-101',
        extractedData: updateData,
        patientNotes: 'I also felt nauseous yesterday morning.',
      );

      expect(updated.reviewStatus, ReviewStatuses.patientEdited);
      expect(updated.patientNotes, 'I also felt nauseous yesterday morning.');
      expect(capturedOptions!.method, 'PATCH');
      expect(
        capturedOptions!.path,
        '/api/v1/patient/clinical-extractions/ext-test-101',
      );
      final reqBody = capturedOptions!.data as Map<String, dynamic>;
      expect(reqBody['patient_notes'], 'I also felt nauseous yesterday morning.');
      expect(reqBody['extracted_data'], isNotNull);
    });

    test('confirmClinicalExtraction calls POST /confirm and returns staged count', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(_mockConfirmJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-abc'),
      );
      final dataSource = ApiClinicalExtractionRemoteDataSource(apiClient: apiClient);

      final confirm = await dataSource.confirmClinicalExtraction('ext-test-101');

      expect(confirm.extractionId, 'ext-test-101');
      expect(confirm.reviewStatus, ReviewStatuses.patientConfirmed);
      expect(confirm.stagedRecordsCount, 7);
      expect(capturedOptions!.method, 'POST');
      expect(
        capturedOptions!.path,
        '/api/v1/patient/clinical-extractions/ext-test-101/confirm',
      );
    });
  });

  group('ClinicalExtractionRepository Error Handling & Retries', () {
    test('transparently retries operation on 401 Unauthorized after restoring session', () async {
      var restoreCalled = false;

      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      fakeRemote.seedExtraction(ClinicalExtractionResponse.fromJson(_mockExtractionJson));

      final stubAuthRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCalled = true;
          // Clear simulated error on restore so retry succeeds
          fakeRemote.simulatedException = null;
          return const AuthUserModel(
            id: 'pat-1',
            phone: '+919876543210',
            role: 'patient',
          );
        },
      );

      final repo = ClinicalExtractionRepository(
        remoteDataSource: fakeRemote,
        authRepository: stubAuthRepo,
      );

      // Simulate a 401 on the first call, then succeed on retry
      fakeRemote.simulatedException = const ApiException(
        statusCode: 401,
        errorCode: 'UNAUTHORIZED',
        message: 'Invalid or expired token',
      );

      final res = await repo.getClinicalExtraction('ext-test-101');
      expect(res.id, 'ext-test-101');
      expect(restoreCalled, isTrue);
    });

    test('403 Forbidden is rethrown without attempting restoreSession', () async {
      var restoreCalled = false;
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      fakeRemote.simulatedException = const ApiException(
        statusCode: 403,
        errorCode: 'FORBIDDEN',
        message: 'Access forbidden to this resource',
      );

      final stubAuthRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCalled = true;
          return null;
        },
      );

      final repo = ClinicalExtractionRepository(
        remoteDataSource: fakeRemote,
        authRepository: stubAuthRepo,
      );

      expect(
        () => repo.getClinicalExtraction('ext-test-101'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(restoreCalled, isFalse);
    });
  });

  group('ClinicalExtractionNotifier State Management', () {
    test('extractClinicalHistory locks concurrent duplicate requests', () async {
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      final container = ProviderContainer(
        overrides: [
          clinicalExtractionRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalExtractionProvider.notifier);

      // Trigger first extraction
      final future1 = notifier.extractClinicalHistory('rec-1');
      // Concurrently trigger duplicate extraction while first is in flight
      final future2 = notifier.extractClinicalHistory('rec-1');

      final result2 = await future2;
      expect(result2, isNull, reason: 'Duplicate in-flight request should be ignored.');

      final result1 = await future1;
      expect(result1, isNotNull);
      expect(result1!.voiceRecordingId, 'rec-1');
      expect(container.read(clinicalExtractionProvider).currentExtraction, isNotNull);
    });

    test('draft edits: adding, updating and removing items updates state.activeData', () {
      final container = ProviderContainer();
      final notifier = container.read(clinicalExtractionProvider.notifier);

      // Add a symptom
      notifier.addSymptom(const SymptomEntry(
        symptom: 'Chills',
        severity: 'Moderate',
      ));

      var state = container.read(clinicalExtractionProvider);
      expect(state.activeData.symptoms.length, 1);
      expect(state.activeData.symptoms.first.symptom, 'Chills');

      // Update the symptom
      notifier.updateSymptom(
        0,
        const SymptomEntry(symptom: 'Severe Chills', severity: 'Severe'),
      );
      state = container.read(clinicalExtractionProvider);
      expect(state.activeData.symptoms.first.symptom, 'Severe Chills');

      // Add medication
      notifier.addMedication(const MedicationEntry(
        medicationName: 'Ibuprofen',
        dosage: '400mg',
      ));
      state = container.read(clinicalExtractionProvider);
      expect(state.activeData.currentMedications.length, 1);

      // Add allergy
      notifier.addAllergy(const AllergyEntry(allergen: 'Peanuts', severity: 'Severe'));
      state = container.read(clinicalExtractionProvider);
      expect(state.activeData.knownAllergies.length, 1);

      // Remove symptom
      notifier.removeSymptom(0);
      state = container.read(clinicalExtractionProvider);
      expect(state.activeData.symptoms, isEmpty);
    });

    test('saveDraft preserves local edits if remote PATCH fails', () async {
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      final initialRecord = ClinicalExtractionResponse.fromJson(_mockExtractionJson);
      fakeRemote.seedExtraction(initialRecord);

      final container = ProviderContainer(
        overrides: [
          clinicalExtractionRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalExtractionProvider.notifier);
      await notifier.loadExtraction('ext-test-101');

      // Modify local draft
      notifier.updateChiefComplaint('New complaint: intense migraine');
      notifier.addSymptom(const SymptomEntry(symptom: 'Photophobia'));

      // Simulate a network failure on PATCH
      fakeRemote.simulatedException = const ApiException(
        statusCode: 500,
        errorCode: 'SERVER_ERROR',
        message: 'Internal server error while saving draft',
      );

      final success = await notifier.saveDraft();
      expect(success, isFalse);

      final state = container.read(clinicalExtractionProvider);
      // Critical check: local edits are PRESERVED and not discarded
      expect(state.activeData.chiefComplaint, 'New complaint: intense migraine');
      expect(state.activeData.symptoms.any((s) => s.symptom == 'Photophobia'), isTrue);
      expect(state.updateError, contains('Internal server error'));
    });

    test('confirmExtraction updates review status and calls profile loadMedicalHistory', () async {
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      final initialRecord = ClinicalExtractionResponse.fromJson(_mockExtractionJson);
      fakeRemote.seedExtraction(initialRecord);

      final fakePatientRemote = FakePatientRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          clinicalExtractionRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          patientRemoteDataSourceProvider.overrideWithValue(fakePatientRemote),
        ],
      );

      // Prime current extraction
      await container.read(clinicalExtractionProvider.notifier).loadExtraction('ext-test-101');

      final result = await container
          .read(clinicalExtractionProvider.notifier)
          .confirmExtraction('ext-test-101');

      expect(result, isNotNull);
      expect(result!.reviewStatus, ReviewStatuses.patientConfirmed);
      expect(result.stagedRecordsCount, 8);

      final state = container.read(clinicalExtractionProvider);
      expect(state.currentExtraction!.isConfirmed, isTrue);
      expect(state.currentExtraction!.reviewStatus, ReviewStatuses.patientConfirmed);
    });
  });

  group('ClinicalExtractionReviewScreen UI Widget Tests', () {
    testWidgets('renders AI draft disclaimer, chief complaint, categories, and confirm CTA',
        (tester) async {
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      fakeRemote.seedExtraction(ClinicalExtractionResponse.fromJson(_mockExtractionJson));
      final fakePatientRemote = FakePatientRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clinicalExtractionRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            patientRemoteDataSourceProvider.overrideWithValue(fakePatientRemote),
          ],
          child: const MaterialApp(
            home: ClinicalExtractionReviewScreen(
              extractionId: 'ext-test-101',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify AI draft safety disclaimer banner is displayed
      expect(find.text('AI-Generated Clinical Intake Draft'), findsOneWidget);
      expect(
        find.textContaining('This is an automated extraction from your voice intake'),
        findsOneWidget,
      );

      // Verify unreviewed status chip
      expect(find.text('Unreviewed Draft'), findsOneWidget);

      // Verify Chief Complaint
      expect(find.text('Chief Complaint'), findsOneWidget);
      expect(
        find.text('High fever and productive cough for 4 days'),
        findsOneWidget,
      );

      // Verify Category Sections
      expect(find.text('Reported Symptoms'), findsOneWidget);
      expect(find.text('High Fever'), findsOneWidget);
      expect(find.text('Productive Cough'), findsOneWidget);
      expect(find.text('Past Medical History'), findsOneWidget);
      expect(find.text('Mild Bronchial Asthma'), findsOneWidget);
      expect(find.text('Current Medications'), findsOneWidget);
      expect(find.text('Paracetamol'), findsOneWidget);
      expect(find.text('Known Allergies'), findsOneWidget);
      expect(find.text('Amoxicillin'), findsOneWidget);

      // Verify Bottom Action Buttons
      expect(find.text('Save Draft Edits'), findsOneWidget);
      expect(find.text('Confirm & Add to Health Records'), findsOneWidget);
    });

    testWidgets('confirmation flow displays explicit confirmation dialog before confirming',
        (tester) async {
      final fakeRemote = FakeClinicalExtractionRemoteDataSource();
      fakeRemote.seedExtraction(ClinicalExtractionResponse.fromJson(_mockExtractionJson));
      final fakePatientRemote = FakePatientRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clinicalExtractionRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            patientRemoteDataSourceProvider.overrideWithValue(fakePatientRemote),
          ],
          child: const MaterialApp(
            home: ClinicalExtractionReviewScreen(
              extractionId: 'ext-test-101',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Scroll down to the confirm button
      final confirmBtn = find.text('Confirm & Add to Health Records');
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Check confirmation dialog content
      expect(find.text('Confirm Clinical Intake'), findsOneWidget);
      expect(
        find.textContaining('Are you sure you want to confirm this clinical information?'),
        findsOneWidget,
      );
      expect(find.textContaining('Pre-existing medical records will NOT be overwritten'), findsOneWidget);

      // Tap 'Confirm & Record'
      final dialogConfirmBtn = find.text('Confirm & Record');
      await tester.tap(dialogConfirmBtn);
      await tester.pumpAndSettle();

      // Verify status transitions to confirmed
      expect(find.text('Confirmed & Saved'), findsOneWidget);
      expect(find.text('Patient Confirmed Clinical Record'), findsOneWidget);
      expect(find.text('Added to Health Records'), findsOneWidget);

      // Save draft and Confirm buttons should no longer be rendered
      expect(find.text('Save Draft Edits'), findsNothing);
      expect(find.text('Confirm & Add to Health Records'), findsNothing);
    });
  });
}
