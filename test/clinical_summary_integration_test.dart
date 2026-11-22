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
import 'package:arogyavani/features/auth/models/auth_state.dart';
import 'package:arogyavani/features/auth/models/auth_user_model.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import 'package:arogyavani/features/clinical_summary/data/api_clinical_summary_remote_data_source.dart';
import 'package:arogyavani/features/clinical_summary/data/clinical_summary_repository.dart';
import 'package:arogyavani/features/clinical_summary/data/fake_clinical_summary_remote_data_source.dart';
import 'package:arogyavani/features/clinical_summary/models/clinical_summary_model.dart';
import 'package:arogyavani/features/clinical_summary/providers/clinical_summary_provider.dart';
import 'package:arogyavani/features/clinical_summary/views/clinical_report_screen.dart';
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

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
        status: AuthStatus.authenticated,
        user: AuthUserModel(id: 'pat-1', phone: '+919876543210'),
      );
}

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------

final Map<String, dynamic> _mockSummaryJson = {
  'id': 'sum-uuid-101',
  'patient_id': 'pat-uuid-001',
  'consultation_id': 'con-uuid-002',
  'voice_recording_id': 'rec-uuid-003',
  'parent_summary_id': null,
  'summary_type': 'patient_layman_summary',
  'summary_state': 'ai_draft',
  'chief_complaint': 'Moderate fever and cough for 4 days',
  'history_of_present_illness':
      'Patient reports fever up to 101 F with productive cough starting 4 days ago.',
  'subjective':
      'Mild asthma history. Non-smoker. No known drug allergies.',
  'objective':
      'Vital parameters reported stable. Normal respiratory rate.',
  'assessment':
      'Likely acute viral/bacterial respiratory tract infection with background asthma.',
  'plan':
      '1. Clinical evaluation by physician.\n2. Rest, hydration, twice-daily temperature logs.',
  'structured_symptoms': [
    {'symptom': 'Fever', 'severity': 'moderate'},
    {'symptom': 'Cough', 'severity': 'mild'},
  ],
  'suggested_diagnoses': [],
  'flagged_red_flags': [],
  'ai_model_name': 'mock-clinical-summary-ai',
  'ai_model_version': '1.0',
  'prompt_template_version': 'v1.0',
  'is_mock': true,
  'is_reviewed_by_doctor': false,
  'doctor_reviewed_at': null,
  'doctor_amendments': null,
  'created_at': '2026-11-22T10:00:00.000Z',
  'updated_at': '2026-11-22T10:00:00.000Z',
};

final Map<String, dynamic> _mockConfirmJson = {
  'message': 'Clinical summary confirmed successfully',
  'summary_id': 'sum-uuid-101',
  'summary_state': 'finalized',
  'confirmed_at': '2026-11-22T10:30:00.000Z',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Clinical Summary Domain Models', () {
    test('ClinicalSummaryGenerateRequest serialization with and without parameters', () {
      const emptyReq = ClinicalSummaryGenerateRequest();
      expect(emptyReq.toJson(), isEmpty);

      const filledReq = ClinicalSummaryGenerateRequest(
        consultationId: 'con-123',
        voiceRecordingId: 'rec-456',
      );
      final json = filledReq.toJson();
      expect(json['consultation_id'], 'con-123');
      expect(json['voice_recording_id'], 'rec-456');
    });

    test('ClinicalSummaryUpdate serialization matching backend extra=forbid', () {
      const update = ClinicalSummaryUpdate(
        chiefComplaint: 'Updated fever complaint',
        assessment: 'Updated assessment note',
      );
      final json = update.toJson();
      expect(json['chief_complaint'], 'Updated fever complaint');
      expect(json['assessment'], 'Updated assessment note');
      expect(json.containsKey('subjective'), isFalse);
      expect(json.containsKey('plan'), isFalse);
    });

    test('ClinicalSummaryResponse parsing, provenance attribution, and lifecycle getters', () {
      final summary = ClinicalSummaryResponse.fromJson(_mockSummaryJson);
      expect(summary.id, 'sum-uuid-101');
      expect(summary.patientId, 'pat-uuid-001');
      expect(summary.isDraft, isTrue);
      expect(summary.isFinalized, isFalse);
      expect(summary.isSuperseded, isFalse);
      expect(summary.canEdit, isTrue);
      expect(summary.canConfirm, isTrue);
      expect(summary.isMock, isTrue);
      expect(summary.displayStateLabel, 'AI-Generated Draft');
      expect(summary.structuredSymptoms.length, 2);

      // Finalized state
      final finalized = summary.copyWith(summaryState: SummaryStates.finalized);
      expect(finalized.isFinalized, isTrue);
      expect(finalized.canEdit, isFalse);
      expect(finalized.canConfirm, isFalse);
      expect(finalized.displayStateLabel, 'Confirmed by Patient');

      // Superseded state
      final superseded = summary.copyWith(summaryState: SummaryStates.superseded);
      expect(superseded.isSuperseded, isTrue);
      expect(superseded.canEdit, isFalse);
      expect(superseded.canConfirm, isFalse);
      expect(superseded.displayStateLabel, 'Superseded Revision');
    });

    test('ClinicalSummaryListResponse and ConfirmResponse parsing', () {
      final list = ClinicalSummaryListResponse.fromJson({
        'items': [_mockSummaryJson],
        'total': 1,
        'skip': 0,
        'limit': 50,
      });
      expect(list.items.length, 1);
      expect(list.total, 1);

      final confirm = ClinicalSummaryConfirmResponse.fromJson(_mockConfirmJson);
      expect(confirm.summaryId, 'sum-uuid-101');
      expect(confirm.summaryState, SummaryStates.finalized);
    });
  });

  group('ApiClinicalSummaryRemoteDataSource Contract Tests', () {
    test('generateClinicalSummary sends Bearer token & optional parameters', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(_mockSummaryJson),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-summary-token'),
      );
      final dataSource = ApiClinicalSummaryRemoteDataSource(apiClient: apiClient);

      final result = await dataSource.generateClinicalSummary(
        consultationId: 'con-uuid-002',
      );

      expect(result.id, 'sum-uuid-101');
      expect(capturedOptions, isNotNull);
      expect(capturedOptions!.path, '/api/v1/patient/clinical-summary/generate');
      expect(capturedOptions!.method, 'POST');
      expect(capturedOptions!.headers['Authorization'], 'Bearer jwt-summary-token');
      expect(capturedOptions!.data, {'consultation_id': 'con-uuid-002'});
    });

    test('listClinicalSummaries passes pagination parameters', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({
            'items': [_mockSummaryJson],
            'total': 1,
            'skip': 0,
            'limit': 25,
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-token'),
      );
      final dataSource = ApiClinicalSummaryRemoteDataSource(apiClient: apiClient);

      final result = await dataSource.listClinicalSummaries(skip: 0, limit: 25);
      expect(result.items.length, 1);
      expect(capturedOptions!.path, '/api/v1/patient/clinical-summary');
      expect(capturedOptions!.queryParameters['limit'], 25);
    });

    test('updateClinicalSummary sends PATCH and returns new revision', () async {
      RequestOptions? capturedOptions;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        capturedOptions = options;
        final revJson = Map<String, dynamic>.from(_mockSummaryJson);
        revJson['id'] = 'sum-uuid-102';
        revJson['parent_summary_id'] = 'sum-uuid-101';
        revJson['chief_complaint'] = 'Amended chief complaint';
        return ResponseBody.fromString(
          jsonEncode(revJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        customDio: dio,
        tokenProvider: const _StaticTokenProvider('jwt-token'),
      );
      final dataSource = ApiClinicalSummaryRemoteDataSource(apiClient: apiClient);

      final revision = await dataSource.updateClinicalSummary(
        'sum-uuid-101',
        const ClinicalSummaryUpdate(chiefComplaint: 'Amended chief complaint'),
      );

      expect(revision.id, 'sum-uuid-102');
      expect(revision.parentSummaryId, 'sum-uuid-101');
      expect(capturedOptions!.method, 'PATCH');
      expect(capturedOptions!.path, '/api/v1/patient/clinical-summary/sum-uuid-101');
      expect(capturedOptions!.data, {'chief_complaint': 'Amended chief complaint'});
    });

    test('confirmClinicalSummary calls POST /confirm and returns finalized response', () async {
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
        tokenProvider: const _StaticTokenProvider('jwt-token'),
      );
      final dataSource = ApiClinicalSummaryRemoteDataSource(apiClient: apiClient);

      final confirm = await dataSource.confirmClinicalSummary('sum-uuid-101');
      expect(confirm.summaryId, 'sum-uuid-101');
      expect(confirm.summaryState, SummaryStates.finalized);
      expect(capturedOptions!.method, 'POST');
      expect(capturedOptions!.path, '/api/v1/patient/clinical-summary/sum-uuid-101/confirm');
    });
  });

  group('ClinicalSummaryRepository 401 Recovery & 403 Rejection', () {
    test('retries on 401 Unauthorized after restoring session', () async {
      var restoreCalled = false;

      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      final stubAuthRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCalled = true;
          fakeRemote.simulatedException = null; // clear so retry succeeds
          return const AuthUserModel(id: 'pat-1', phone: '+919876543210');
        },
      );

      final repo = ClinicalSummaryRepository(
        remoteDataSource: fakeRemote,
        authRepository: stubAuthRepo,
      );

      fakeRemote.simulatedException = const ApiException(
        statusCode: 401,
        errorCode: 'UNAUTHORIZED',
        message: 'Expired JWT',
      );

      final res = await repo.getClinicalSummary('sum-uuid-101');
      expect(res.id, 'sum-uuid-101');
      expect(restoreCalled, isTrue);
    });

    test('403 Forbidden is rethrown without attempting restoreSession', () async {
      var restoreCalled = false;

      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.simulatedException = const ApiException(
        statusCode: 403,
        errorCode: 'FORBIDDEN',
        message: 'Access forbidden',
      );

      final stubAuthRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCalled = true;
          return null;
        },
      );

      final repo = ClinicalSummaryRepository(
        remoteDataSource: fakeRemote,
        authRepository: stubAuthRepo,
      );

      expect(
        () => repo.getClinicalSummary('sum-uuid-101'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(restoreCalled, isFalse);
    });
  });

  group('ClinicalSummaryNotifier State Management & Provenance Safety', () {
    test('duplicate generation requests are locked while in flight', () async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      final container = ProviderContainer(
        overrides: [
          clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalSummaryProvider.notifier);

      final future1 = notifier.generateSummary();
      final future2 = notifier.generateSummary();

      final res2 = await future2;
      expect(res2, isNull, reason: 'Concurrent generation call must be locked and rejected.');

      final res1 = await future1;
      expect(res1, isNotNull);
      expect(container.read(clinicalSummaryProvider).currentSummary, isNotNull);
    });

    test('unsaved draft edits are preserved in state when saveDraft fails', () async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      final container = ProviderContainer(
        overrides: [
          clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalSummaryProvider.notifier);
      await notifier.loadSummary('sum-uuid-101');

      // Edit fields locally
      notifier.updateChiefComplaint('Local unsaved complaint');
      notifier.updatePlan('Local unsaved plan');

      // Simulate network failure
      fakeRemote.simulatedException = const ApiException(
        statusCode: 500,
        errorCode: 'SERVER_ERROR',
        message: 'Backend failed to create revision',
      );

      final success = await notifier.saveDraft();
      expect(success, isFalse);

      final state = container.read(clinicalSummaryProvider);
      // Critical check: local edits are PRESERVED and not discarded
      expect(state.activeChiefComplaint, 'Local unsaved complaint');
      expect(state.activePlan, 'Local unsaved plan');
      expect(state.updateError, contains('Backend failed'));
    });

    test('successful saveDraft transitions to new revision linked via parentSummaryId', () async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      final container = ProviderContainer(
        overrides: [
          clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalSummaryProvider.notifier);
      await notifier.loadSummary('sum-uuid-101');

      notifier.updateChiefComplaint('Amended chief complaint');

      final success = await notifier.saveDraft();
      expect(success, isTrue);

      final state = container.read(clinicalSummaryProvider);
      expect(state.currentSummary, isNotNull);
      expect(state.currentSummary!.parentSummaryId, 'sum-uuid-101');
      expect(state.currentSummary!.chiefComplaint, 'Amended chief complaint');
    });

    test('confirmSummary finalizes state without modifying medical history', () async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      final container = ProviderContainer(
        overrides: [
          clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalSummaryProvider.notifier);
      await notifier.loadSummary('sum-uuid-101');

      final result = await notifier.confirmSummary('sum-uuid-101');
      expect(result, isNotNull);
      expect(result!.summaryState, SummaryStates.finalized);

      final state = container.read(clinicalSummaryProvider);
      expect(state.currentSummary!.isFinalized, isTrue);

      // Verify medical history state is NOT modified
      final profileState = container.read(profileNotifierProvider);
      expect(profileState.isLoadingMedicalHistory, isFalse);
    });

    test('no automatic confirmation occurs on generation or load', () async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      final container = ProviderContainer(
        overrides: [
          clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );

      final notifier = container.read(clinicalSummaryProvider.notifier);
      final generated = await notifier.generateSummary();

      expect(generated!.isFinalized, isFalse);
      expect(generated.isDraft, isTrue);
      expect(container.read(clinicalSummaryProvider).currentSummary!.isFinalized, isFalse);
    });
  });

  group('ClinicalReportScreen UI Widget Tests', () {
    testWidgets('empty state is shown in real-auth mode when no summary is loaded (no fabricated data)',
        (tester) async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(() => _FakeAuthNotifier()),
          ],
          child: const MaterialApp(
            home: ClinicalReportScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify empty state is displayed and sample data is NOT shown
      expect(find.text('No Clinical Summary Generated Yet'), findsOneWidget);
      expect(find.text('Generate Clinical Summary'), findsOneWidget);
      expect(find.text('Token #12'), findsNothing);
      expect(find.text('Hamzali Khan'), findsNothing);
    });

    testWidgets('renders backend summary with SOAP sections, disclaimer, and confirm button',
        (tester) async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(() => _FakeAuthNotifier()),
          ],
          child: const MaterialApp(
            home: ClinicalReportScreen(summaryId: 'sum-uuid-101'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify header and status badge
      expect(find.text('Doctor-Ready Clinical Report'), findsOneWidget);
      expect(find.text('AI Draft'), findsOneWidget);

      // Verify Physician Disclaimer Banner
      expect(find.textContaining('Informational AI Summary · Requires Physician Review'), findsOneWidget);

      // Verify Chief Complaint
      expect(find.text('Chief Complaint:'), findsOneWidget);
      expect(find.text('Moderate fever and cough for 4 days'), findsOneWidget);

      // Verify SOAP Section Headings
      expect(find.text('History of Present Illness (HPI):'), findsOneWidget);
      expect(find.text('Subjective (S) — Patient Background'), findsOneWidget);
      expect(find.text('Objective (O) — Factual Observations'), findsOneWidget);
      expect(find.text('Assessment (A) — Clinical Observations'), findsOneWidget);
      expect(find.text('Plan (P) — Follow-up & Care Plan'), findsOneWidget);

      // Verify Confirm CTA
      expect(find.text('Confirm Clinical Summary'), findsOneWidget);
    });

    testWidgets('confirmation modal requires explicit confirmation before finalizing summary',
        (tester) async {
      final fakeRemote = FakeClinicalSummaryRemoteDataSource();
      fakeRemote.seedSummary(ClinicalSummaryResponse.fromJson(_mockSummaryJson));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clinicalSummaryRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(() => _FakeAuthNotifier()),
          ],
          child: const MaterialApp(
            home: ClinicalReportScreen(summaryId: 'sum-uuid-101'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Confirm CTA
      final confirmBtn = find.text('Confirm Clinical Summary');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Check confirmation dialog content
      expect(find.text('Confirm Clinical Summary'), findsNWidgets(2)); // Button & Dialog Title
      expect(
        find.textContaining('Are you sure you want to finalize this clinical summary?'),
        findsOneWidget,
      );
      expect(find.textContaining('Underlying confirmed medical history records will NOT be modified'), findsOneWidget);

      // Tap 'Confirm & Finalize'
      final dialogFinalizeBtn = find.text('Confirm & Finalize');
      await tester.tap(dialogFinalizeBtn);
      await tester.pumpAndSettle();

      // State transitions to confirmed
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Done & Return to Dashboard'), findsOneWidget);
    });
  });
}
