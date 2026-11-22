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
import 'package:arogyavani/features/records/data/api_patient_share_remote_data_source.dart';
import 'package:arogyavani/features/records/data/fake_patient_share_remote_data_source.dart';
import 'package:arogyavani/features/records/data/patient_share_repository.dart';
import 'package:arogyavani/features/records/models/patient_share_model.dart';
import 'package:arogyavani/features/records/providers/patient_share_provider.dart';
import 'package:arogyavani/features/records/views/doctor_qr_screen.dart';
import 'package:arogyavani/features/records/views/share_access_status_screen.dart';
import 'package:arogyavani/features/records/widgets/qr_code_display.dart';

// ---------------------------------------------------------------------------
// Test Doubles & Mocks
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Patient Share Domain Models & Schemas', () {
    test('PatientShareCreateRequest formats valid payload without extra fields', () {
      const requestWithPin = PatientShareCreateRequest(
        doctorId: '00000000-0000-0000-0000-000000000001',
        shareScope: ShareScopes.fullSummary,
        allowedCategories: ['medical_history', 'prescriptions'],
        purposeOfAccess: ConsentPurposes.consultation,
        pin: '1234',
        targetConsultationId: '00000000-0000-0000-0000-000000000002',
      );

      final json = requestWithPin.toJson();
      expect(json['doctor_id'], '00000000-0000-0000-0000-000000000001');
      expect(json['share_scope'], 'full_summary');
      expect(json['allowed_categories'], ['medical_history', 'prescriptions']);
      expect(json['purpose_of_access'], 'consultation');
      expect(json['pin'], '1234');
      expect(json['target_consultation_id'], '00000000-0000-0000-0000-000000000002');
      // Must not contain unpermitted extra fields like expires_in_minutes or patient_id
      expect(json.containsKey('expires_in_minutes'), isFalse);
      expect(json.containsKey('patient_id'), isFalse);

      const requestMinimal = PatientShareCreateRequest(
        doctorId: '00000000-0000-0000-0000-000000000001',
      );
      final jsonMinimal = requestMinimal.toJson();
      expect(jsonMinimal.containsKey('pin'), isFalse);
      expect(jsonMinimal.containsKey('target_consultation_id'), isFalse);
      expect(jsonMinimal['share_scope'], 'full_summary');
      expect(jsonMinimal['allowed_categories'], ['all']);
    });

    test('PatientShareCreateResponse decodes raw qr_token and metadata correctly', () {
      final now = DateTime.now().toUtc();
      final expires = now.add(const Duration(minutes: 15));

      final json = {
        'id': 'share-uuid-1',
        'patient_id': 'patient-uuid-1',
        'doctor_id': 'doctor-uuid-1',
        'share_scope': 'full_summary',
        'allowed_categories': ['all'],
        'status': 'active',
        'expires_at': expires.toIso8601String(),
        'qr_token': 'raw_crypto_urlsafe_token_string_here_12345',
        'has_pin': true,
        'created_at': now.toIso8601String(),
      };

      final response = PatientShareCreateResponse.fromJson(json);
      expect(response.id, 'share-uuid-1');
      expect(response.patientId, 'patient-uuid-1');
      expect(response.doctorId, 'doctor-uuid-1');
      expect(response.shareScope, 'full_summary');
      expect(response.status, 'active');
      expect(response.qrToken, 'raw_crypto_urlsafe_token_string_here_12345');
      expect(response.hasPin, isTrue);
      expect(response.isExpired, isFalse);
      expect(response.remainingTime.inMinutes, greaterThanOrEqualTo(14));
      expect(response.formattedRemainingTime, isNotEmpty);
    });

    test('PatientShareSummaryResponse computes status and lifetime helpers', () {
      final now = DateTime.now().toUtc();

      final activeJson = {
        'id': 'share-uuid-2',
        'patient_id': 'patient-uuid-1',
        'doctor_id': 'doctor-uuid-1',
        'share_scope': 'prescriptions_only',
        'status': 'active',
        'expires_at': now.add(const Duration(minutes: 10)).toIso8601String(),
        'has_pin': false,
        'created_at': now.toIso8601String(),
      };
      final active = PatientShareSummaryResponse.fromJson(activeJson);
      expect(active.isActive, isTrue);
      expect(active.isExpired, isFalse);
      expect(active.isRevoked, isFalse);
      expect(active.isRedeemed, isFalse);

      final revokedJson = {
        'id': 'share-uuid-3',
        'patient_id': 'patient-uuid-1',
        'doctor_id': null,
        'share_scope': 'lab_reports_only',
        'status': 'revoked',
        'expires_at': now.add(const Duration(minutes: 5)).toIso8601String(),
        'revoked_at': now.toIso8601String(),
        'has_pin': false,
        'created_at': now.toIso8601String(),
      };
      final revoked = PatientShareSummaryResponse.fromJson(revokedJson);
      expect(revoked.isActive, isFalse);
      expect(revoked.isRevoked, isTrue);

      final expiredJson = {
        'id': 'share-uuid-4',
        'patient_id': 'patient-uuid-1',
        'doctor_id': null,
        'share_scope': 'full_summary',
        'status': 'active',
        'expires_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
        'has_pin': false,
        'created_at': now.subtract(const Duration(minutes: 20)).toIso8601String(),
      };
      final expired = PatientShareSummaryResponse.fromJson(expiredJson);
      expect(expired.isActive, isFalse);
      expect(expired.isExpired, isTrue);
    });

    test('PatientShareRevokeResponse decodes revocation response', () {
      final now = DateTime.now().toUtc();
      final json = {
        'share_id': 'share-uuid-5',
        'status': 'revoked',
        'revoked_at': now.toIso8601String(),
        'message': 'Share grant and associated access sessions successfully revoked.',
      };

      final response = PatientShareRevokeResponse.fromJson(json);
      expect(response.shareId, 'share-uuid-5');
      expect(response.status, 'revoked');
      expect(response.message, contains('successfully revoked'));
    });
  });

  group('2. ApiPatientShareRemoteDataSource HTTP contract tests', () {
    late Dio dio;
    late ApiClient apiClient;
    late ApiPatientShareRemoteDataSource dataSource;

    test('POST /api/v1/patient/shares creates share and returns ephemeral qr_token', () async {
      final now = DateTime.now().toUtc();
      final expectedPayload = {
        'id': 'share-101',
        'patient_id': 'pat-1',
        'doctor_id': '00000000-0000-0000-0000-000000000001',
        'share_scope': 'full_summary',
        'allowed_categories': ['all'],
        'status': 'active',
        'expires_at': now.add(const Duration(minutes: 15)).toIso8601String(),
        'qr_token': 'test_ephemeral_token_xyz987',
        'has_pin': false,
        'created_at': now.toIso8601String(),
      };

      dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'POST');
        expect(options.path, '/api/v1/patient/shares');
        final data = options.data as Map<String, dynamic>;
        expect(data['doctor_id'], '00000000-0000-0000-0000-000000000001');

        return ResponseBody.fromString(
          jsonEncode(expectedPayload),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      apiClient = ApiClient(customDio: dio, tokenProvider: const _StaticTokenProvider('valid-jwt'));
      dataSource = ApiPatientShareRemoteDataSource(apiClient: apiClient);

      final result = await dataSource.createShare(
        const PatientShareCreateRequest(
          doctorId: '00000000-0000-0000-0000-000000000001',
        ),
      );

      expect(result.id, 'share-101');
      expect(result.qrToken, 'test_ephemeral_token_xyz987');
      expect(result.status, 'active');
    });

    test('GET /api/v1/patient/shares returns list of patient shares', () async {
      final now = DateTime.now().toUtc();
      final expectedList = [
        {
          'id': 'share-101',
          'patient_id': 'pat-1',
          'doctor_id': 'doc-1',
          'share_scope': 'full_summary',
          'status': 'active',
          'expires_at': now.add(const Duration(minutes: 15)).toIso8601String(),
          'has_pin': false,
          'created_at': now.toIso8601String(),
        },
      ];

      dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/patient/shares');
        return ResponseBody.fromString(
          jsonEncode(expectedList),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      apiClient = ApiClient(customDio: dio, tokenProvider: const _StaticTokenProvider('valid-jwt'));
      dataSource = ApiPatientShareRemoteDataSource(apiClient: apiClient);

      final shares = await dataSource.listShares();
      expect(shares.length, 1);
      expect(shares.first.id, 'share-101');
      expect(shares.first.status, 'active');
    });

    test('POST /api/v1/patient/shares/{id}/revoke immediately revokes share', () async {
      final now = DateTime.now().toUtc();
      final expectedRevoke = {
        'share_id': 'share-101',
        'status': 'revoked',
        'revoked_at': now.toIso8601String(),
        'message': 'Share grant and associated access sessions successfully revoked.',
      };

      dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'POST');
        expect(options.path, '/api/v1/patient/shares/share-101/revoke');
        return ResponseBody.fromString(
          jsonEncode(expectedRevoke),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      apiClient = ApiClient(customDio: dio, tokenProvider: const _StaticTokenProvider('valid-jwt'));
      dataSource = ApiPatientShareRemoteDataSource(apiClient: apiClient);

      final result = await dataSource.revokeShare('share-101');
      expect(result.shareId, 'share-101');
      expect(result.status, 'revoked');
    });
  });

  group('3. PatientShareRepository 401 Recovery & 403 Access Control', () {
    test('401 Unauthorized triggers session restore and transparent retry', () async {
      int restoreCount = 0;

      final fakeRemote = FakePatientShareRemoteDataSource();
      // Configure to throw 401 on first call
      fakeRemote.simulatedException = const ApiException(
        statusCode: 401,
        errorCode: 'TOKEN_EXPIRED',
        message: 'Signature has expired',
      );

      final authRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCount++;
          // Clear simulated error for the retry
          fakeRemote.simulatedException = null;
          return const AuthUserModel(id: 'pat-1', phone: '+919876543210');
        },
      );

      final repository = PatientShareRepository(
        remoteDataSource: fakeRemote,
        authRepository: authRepo,
      );

      final result = await repository.createShare(
        const PatientShareCreateRequest(doctorId: 'doc-1'),
      );

      expect(restoreCount, 1);
      expect(fakeRemote.createCallCount, 2);
      expect(result.qrToken, isNotEmpty);
    });

    test('403 Forbidden is NOT retried and is immediately rethrown', () async {
      int restoreCount = 0;

      final fakeRemote = FakePatientShareRemoteDataSource();
      fakeRemote.simulatedException = const ApiException(
        statusCode: 403,
        errorCode: 'DOCTOR_NOT_VERIFIED',
        message: 'Doctor credentials must be verified before sharing records.',
      );

      final authRepo = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCount++;
          return const AuthUserModel(id: 'pat-1', phone: '+919876543210');
        },
      );

      final repository = PatientShareRepository(
        remoteDataSource: fakeRemote,
        authRepository: authRepo,
      );

      expect(
        () => repository.createShare(const PatientShareCreateRequest(doctorId: 'doc-1')),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );

      expect(restoreCount, 0); // Must NOT restore session on 403
    });
  });

  group('4. Token Privacy, Redaction & Memory Hygiene', () {
    test('SanitizedLoggingInterceptor redacts qr_token and pin keys', () {
      final interceptor = SanitizedLoggingInterceptor();
      final payload = {
        'doctor_id': 'doc-1',
        'pin': '9876',
        'qr_token': 'plaintext_secret_token_never_log',
        'token_hash': 'sha256hash123',
        'share_token': 'shareToken456',
        'share_scope': 'full_summary',
      };

      final sanitized = (interceptor.sanitizeForTesting(payload) as Map).cast<String, dynamic>();
      expect(sanitized['pin'], '[REDACTED]');
      expect(sanitized['qr_token'], '[REDACTED]');
      expect(sanitized['token_hash'], '[REDACTED]');
      expect(sanitized['share_token'], '[REDACTED]');
      expect(sanitized['share_scope'], 'full_summary');
    });

    test('PatientShareNotifier.clearActiveQrToken wipes transient credentials from memory', () async {
      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      final container = ProviderContainer(
        overrides: [
          patientShareRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(patientShareProvider.notifier);

      // Create a share
      final created = await notifier.createShare(
        doctorId: 'doc-1',
        consentConfirmed: true,
      );
      expect(created, isNotNull);
      expect(container.read(patientShareProvider).activeQrToken, isNotNull);
      expect(container.read(patientShareProvider).activeCreatedShare, isNotNull);

      // Wipe from memory
      notifier.clearActiveQrToken();
      expect(container.read(patientShareProvider).activeQrToken, isNull);
      expect(container.read(patientShareProvider).activeCreatedShare, isNull);
    });
  });

  group('5. Consent Enforcement & State Transitions', () {
    test('Creating share without explicit consent fails with validation error', () async {
      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      final container = ProviderContainer(
        overrides: [
          patientShareRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(patientShareProvider.notifier);

      final result = await notifier.createShare(
        doctorId: 'doc-1',
        consentConfirmed: false, // Refused consent
      );

      expect(result, isNull);
      expect(container.read(patientShareProvider).createError, contains('consent is required'));
      expect(fakeRemote.createCallCount, 0); // Never hits the network
    });

    test('Creating and then revoking transitions share status across state and list', () async {
      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      final container = ProviderContainer(
        overrides: [
          patientShareRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(patientShareProvider.notifier);

      // Create share
      final share = await notifier.createShare(
        doctorId: 'doc-1',
        consentConfirmed: true,
      );
      expect(share, isNotNull);
      expect(container.read(patientShareProvider).sharesList.length, 1);
      expect(container.read(patientShareProvider).sharesList.first.status, 'active');

      // Revoke share
      final success = await notifier.revokeShare(share!.id);
      expect(success, isTrue);
      expect(container.read(patientShareProvider).sharesList.first.status, 'revoked');
      expect(container.read(patientShareProvider).activeCreatedShare?.status, 'revoked');
    });
  });

  group('6. UI & Widget Integration Tests', () {
    testWidgets('DoctorQrScreen renders raw QR token and Revoke button', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            patientShareRepositoryProvider.overrideWithValue(repository),
            authProvider.overrideWith(_FakeAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorQrScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Doctor Access Pass'), findsOneWidget);
      expect(find.byType(QrCodeDisplay), findsOneWidget);
      expect(find.text('Revoke Doctor Access Now'), findsOneWidget);
    });

    testWidgets('Tapping Revoke Doctor Access Now shows confirmation dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            patientShareRepositoryProvider.overrideWithValue(repository),
            authProvider.overrideWith(_FakeAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorQrScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Revoke Doctor Access Now'));
      await tester.pumpAndSettle();

      // Verify confirmation dialog
      expect(find.text('Revoke Doctor Access?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Revoke Access'), findsOneWidget);

      // Confirm revocation
      await tester.tap(find.text('Revoke Access'));
      await tester.pumpAndSettle();

      expect(find.text('Doctor access pass terminated immediately.'), findsOneWidget);
    });

    testWidgets('ShareAccessStatusScreen lists active/historical grants and handles revoke', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakePatientShareRemoteDataSource();
      final repository = PatientShareRepository(remoteDataSource: fakeRemote);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            patientShareRepositoryProvider.overrideWithValue(repository),
            authProvider.overrideWith(_FakeAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: ShareAccessStatusScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Access Status & Audit Log'), findsOneWidget);
      expect(find.text('Sharing Grants History:'), findsOneWidget);
      expect(find.text('Full Medical Summary'), findsOneWidget);
      expect(find.text('Revoke Grant'), findsOneWidget);

      // Tap Revoke Grant in list
      await tester.tap(find.text('Revoke Grant'));
      await tester.pumpAndSettle();

      expect(find.text('Revoke Doctor Access?'), findsOneWidget);
      await tester.tap(find.text('Revoke Access'));
      await tester.pumpAndSettle();

      expect(find.text('Doctor access revoked immediately.'), findsOneWidget);
    });
  });
}
