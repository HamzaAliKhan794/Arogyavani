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
import 'package:arogyavani/features/doctor/data/api_doctor_remote_data_source.dart';
import 'package:arogyavani/features/doctor/data/fake_doctor_remote_data_source.dart';
import 'package:arogyavani/features/doctor/data/doctor_repository.dart';
import 'package:arogyavani/features/doctor/models/doctor_models.dart';
import 'package:arogyavani/features/doctor/providers/doctor_provider.dart';
import 'package:arogyavani/features/doctor/views/doctor_dashboard_screen.dart';
import 'package:arogyavani/features/doctor/views/doctor_shared_records_screen.dart';
import 'package:arogyavani/features/doctor/views/doctor_shared_record_detail_screen.dart';
import 'package:arogyavani/features/profile/views/doctor_profile_screen.dart';
import 'package:arogyavani/features/records/views/doctor_qr_scanner_screen.dart';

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

class _FakeDoctorAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
        status: AuthStatus.authenticated,
        user: AuthUserModel(id: 'doc-user-1', phone: '+919123456789'),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Doctor Domain Models & Schemas', () {
    test('DoctorVerificationStatuses defines correct statuses', () {
      expect(DoctorVerificationStatuses.verified, 'verified');
      expect(DoctorVerificationStatuses.pending, 'pending');
      expect(DoctorVerificationStatuses.rejected, 'rejected');
      expect(DoctorVerificationStatuses.suspended, 'suspended');
    });

    test('DoctorProfileUpdate serializes whitelisted fields without extras', () {
      const update = DoctorProfileUpdate(
        fullName: 'Dr. Rajesh Sharma, MD',
        specialization: 'Internal Medicine & Diabetology',
        qualificationDegrees: 'MBBS, MD',
        yearsOfExperience: 15,
        clinicHospitalAffiliation: 'Apollo Hospital',
      );

      final json = update.toJson();
      expect(json['full_name'], 'Dr. Rajesh Sharma, MD');
      expect(json['specialization'], 'Internal Medicine & Diabetology');
      expect(json['qualification_degrees'], 'MBBS, MD');
      expect(json['years_of_experience'], 15);
      expect(json['clinic_hospital_affiliation'], 'Apollo Hospital');
      expect(json.containsKey('verification_status'), isFalse);
      expect(json.containsKey('medical_registration_number'), isFalse);
    });

    test('DoctorProfileResponse deserializes correctly and computes status getters', () {
      final now = DateTime.now().toUtc();
      final json = {
        'id': 'doc-123',
        'user_id': 'user-123',
        'phone_number': '+919123456789',
        'role': 'doctor',
        'is_active': true,
        'full_name': 'Dr. Rajesh Sharma',
        'specialization': 'General Medicine',
        'medical_registration_number': 'MCI-88421-DEL',
        'medical_council_name': 'Delhi Medical Council',
        'qualification_degrees': 'MBBS, MD',
        'years_of_experience': 14,
        'clinic_hospital_affiliation': 'AIIMS Delhi',
        'verification_status': 'verified',
        'is_verified': true,
        'verified_at': now.toIso8601String(),
        'verification_notes': 'Verified via council registry',
        'verification_provider': 'national_registry',
        'created_at': now.subtract(const Duration(days: 30)).toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      final profile = DoctorProfileResponse.fromJson(json);
      expect(profile.id, 'doc-123');
      expect(profile.isVerified, isTrue);
      expect(profile.isPending, isFalse);
      expect(profile.isSuspended, isFalse);
      expect(profile.isRejected, isFalse);
    });

    test('DoctorVerificationStatusResponse deserializes correctly', () {
      final now = DateTime.now().toUtc();
      final json = {
        'doctor_id': 'doc-123',
        'user_id': 'user-123',
        'full_name': 'Dr. Rajesh Sharma',
        'medical_registration_number': 'MCI-88421-DEL',
        'medical_council_name': 'Delhi Medical Council',
        'verification_status': 'pending',
        'is_verified': false,
        'verified_at': null,
        'verification_notes': 'Pending council certificate upload',
        'verification_provider': 'manual_review',
        'created_at': now.toIso8601String(),
      };

      final status = DoctorVerificationStatusResponse.fromJson(json);
      expect(status.doctorId, 'doc-123');
      expect(status.verificationStatus, 'pending');
      expect(status.isVerified, isFalse);
      expect(status.verificationNotes, 'Pending council certificate upload');
    });

    test('DoctorShareRedeemRequest serializes token and pin correctly', () {
      const req = DoctorShareRedeemRequest(qrToken: 'raw_qr_token_abc', pin: '4892');
      final json = req.toJson();
      expect(json['qr_token'], 'raw_qr_token_abc');
      expect(json['pin'], '4892');

      const reqNoPin = DoctorShareRedeemRequest(qrToken: 'raw_qr_token_abc');
      final jsonNoPin = reqNoPin.toJson();
      expect(jsonNoPin.containsKey('pin'), isFalse);
    });

    test('DoctorShareRedeemResponse deserializes correctly', () {
      final now = DateTime.now().toUtc();
      final json = {
        'share_id': 'share-abc',
        'patient_id': 'patient-xyz',
        'doctor_id': 'doc-123',
        'share_scope': 'full_summary',
        'status': 'redeemed',
        'session_valid_until': now.add(const Duration(hours: 24)).toIso8601String(),
        'redeemed_at': now.toIso8601String(),
        'message': 'Record share successfully redeemed.',
      };

      final resp = DoctorShareRedeemResponse.fromJson(json);
      expect(resp.shareId, 'share-abc');
      expect(resp.status, 'redeemed');
      expect(resp.sessionValidUntil.isAfter(DateTime.now()), isTrue);
    });

    test('DoctorSharedClinicalRecordsResponse checks session expiration', () {
      final now = DateTime.now().toUtc();
      final active = DoctorSharedClinicalRecordsResponse(
        shareId: 'share-1',
        patientId: 'patient-1',
        shareScope: 'full_summary',
        sessionValidUntil: now.add(const Duration(hours: 12)),
        patientProfile: {'full_name': 'HAMZALI KHAN'},
        medicalHistory: const [],
        prescriptions: const [],
        clinicalSummaries: const [],
      );

      expect(active.isSessionExpired, isFalse);
      expect(active.remainingSessionTime.inHours, greaterThanOrEqualTo(11));

      final expired = DoctorSharedClinicalRecordsResponse(
        shareId: 'share-2',
        patientId: 'patient-1',
        shareScope: 'full_summary',
        sessionValidUntil: now.subtract(const Duration(minutes: 5)),
        patientProfile: {'full_name': 'HAMZALI KHAN'},
        medicalHistory: const [],
        prescriptions: const [],
        clinicalSummaries: const [],
      );

      expect(expired.isSessionExpired, isTrue);
      expect(expired.remainingSessionTime, Duration.zero);
    });
  });

  group('2. ApiDoctorRemoteDataSource HTTP Contract Tests', () {
    late Dio testDio;
    late ApiClient testApiClient;
    late ApiDoctorRemoteDataSource dataSource;

    setUp(() {
      testDio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000'));
      testApiClient = ApiClient(
        tokenProvider: const _StaticTokenProvider('test-doctor-token'),
        customDio: testDio,
      );
      dataSource = ApiDoctorRemoteDataSource(apiClient: testApiClient);
    });

    test('getProfile sends GET /api/v1/doctor/profile', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/doctor/profile');
        expect(options.headers['Authorization'], 'Bearer test-doctor-token');

        final body = jsonEncode({
          'id': 'doc-1',
          'user_id': 'u-1',
          'phone_number': '+919123456789',
          'role': 'doctor',
          'is_active': true,
          'full_name': 'Dr. Rajesh Sharma, MD',
          'specialization': 'General Medicine',
          'medical_registration_number': 'MCI-88421-DEL',
          'medical_council_name': 'Delhi Medical Council',
          'qualification_degrees': 'MBBS, MD',
          'years_of_experience': 14,
          'clinic_hospital_affiliation': 'AIIMS Delhi',
          'verification_status': 'verified',
          'is_verified': true,
          'verified_at': DateTime.now().toUtc().toIso8601String(),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final profile = await dataSource.getProfile();
      expect(profile.fullName, 'Dr. Rajesh Sharma, MD');
      expect(profile.medicalRegistrationNumber, 'MCI-88421-DEL');
    });

    test('updateProfile sends PATCH /api/v1/doctor/profile with whitelisted payload', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'PATCH');
        expect(options.path, '/api/v1/doctor/profile');
        expect(options.data['years_of_experience'], 16);

        final body = jsonEncode({
          'id': 'doc-1',
          'user_id': 'u-1',
          'phone_number': '+919123456789',
          'role': 'doctor',
          'is_active': true,
          'full_name': 'Dr. Rajesh Sharma, MD',
          'specialization': 'General Medicine',
          'medical_registration_number': 'MCI-88421-DEL',
          'medical_council_name': 'Delhi Medical Council',
          'qualification_degrees': 'MBBS, MD',
          'years_of_experience': 16,
          'clinic_hospital_affiliation': 'AIIMS Delhi',
          'verification_status': 'verified',
          'is_verified': true,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final updated = await dataSource.updateProfile(const DoctorProfileUpdate(yearsOfExperience: 16));
      expect(updated.yearsOfExperience, 16);
    });

    test('getVerificationStatus sends GET /api/v1/doctor/verification-status', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/doctor/verification-status');

        final body = jsonEncode({
          'doctor_id': 'doc-1',
          'user_id': 'u-1',
          'full_name': 'Dr. Rajesh Sharma',
          'medical_registration_number': 'MCI-88421-DEL',
          'medical_council_name': 'Delhi Medical Council',
          'verification_status': 'verified',
          'is_verified': true,
          'verified_at': DateTime.now().toUtc().toIso8601String(),
          'verification_notes': 'Council verified',
          'verification_provider': 'registry',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final status = await dataSource.getVerificationStatus();
      expect(status.isVerified, isTrue);
      expect(status.medicalCouncilName, 'Delhi Medical Council');
    });

    test('redeemShare sends POST /api/v1/doctor/shares/redeem', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'POST');
        expect(options.path, '/api/v1/doctor/shares/redeem');
        expect(options.data['qr_token'], 'token_xyz');
        expect(options.data['pin'], '1234');

        final body = jsonEncode({
          'share_id': 'sh-101',
          'patient_id': 'pat-202',
          'doctor_id': 'doc-1',
          'share_scope': 'full_summary',
          'status': 'redeemed',
          'session_valid_until': DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
          'redeemed_at': DateTime.now().toUtc().toIso8601String(),
          'message': 'Share redeemed.',
        });

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final resp = await dataSource.redeemShare(
        const DoctorShareRedeemRequest(qrToken: 'token_xyz', pin: '1234'),
      );
      expect(resp.shareId, 'sh-101');
      expect(resp.status, 'redeemed');
    });

    test('listSharedRecords sends GET /api/v1/doctor/shared-records', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/doctor/shared-records');

        final body = jsonEncode([
          {
            'share_id': 'sh-1',
            'patient_id': 'pat-1',
            'share_scope': 'full_summary',
            'status': 'redeemed',
            'session_valid_until': DateTime.now().toUtc().add(const Duration(hours: 20)).toIso8601String(),
            'redeemed_at': DateTime.now().toUtc().toIso8601String(),
            'created_at': DateTime.now().toUtc().toIso8601String(),
          }
        ]);

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final list = await dataSource.listSharedRecords();
      expect(list.length, 1);
      expect(list.first.shareId, 'sh-1');
    });

    test('getSharedRecordDetail sends GET /api/v1/doctor/shared-records/{share_id}', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/api/v1/doctor/shared-records/sh-101');

        final body = jsonEncode({
          'share_id': 'sh-101',
          'patient_id': 'pat-202',
          'share_scope': 'full_summary',
          'session_valid_until': DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
          'patient_profile': {'full_name': 'HAMZALI KHAN'},
          'medical_history': [
            {'id': 'mh-1', 'title': 'Asthma', 'category': 'chronic_condition'}
          ],
          'prescriptions': [],
          'clinical_summaries': [],
        });

        return ResponseBody.fromString(body, 200, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      final detail = await dataSource.getSharedRecordDetail('sh-101');
      expect(detail.shareId, 'sh-101');
      expect(detail.patientProfile?['full_name'], 'HAMZALI KHAN');
      expect(detail.medicalHistory?.length, 1);
    });

    test('Translates 403 DOCTOR_NOT_VERIFIED into ApiException', () async {
      testDio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        final body = jsonEncode({
          'detail': {
            'error_code': 'DOCTOR_NOT_VERIFIED',
            'message': 'Doctor credentials must be verified before redeeming clinical shares.',
          }
        });
        return ResponseBody.fromString(body, 403, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
      });

      expect(
        () => dataSource.redeemShare(const DoctorShareRedeemRequest(qrToken: 'tok')),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'DOCTOR_NOT_VERIFIED')),
      );
    });
  });

  group('3. DoctorRepository Authorization & 401 Session Refresh', () {
    test('Refreshes session on 401 and retries operation successfully', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      bool sessionRestored = false;

      final stubAuth = _StubAuthRepository(
        onRestoreSession: () async {
          sessionRestored = true;
          // Clear exception so retry succeeds
          fakeRemote.simulatedException = null;
          return const AuthUserModel(id: 'doc-user-1', phone: '+919123456789');
        },
      );

      final repo = DoctorRepository(remoteDataSource: fakeRemote, authRepository: stubAuth);

      // Force 401 on first call
      fakeRemote.simulatedException = const ApiException(
        statusCode: 401,
        errorCode: 'UNAUTHORIZED',
        message: 'Token expired',
      );

      final profile = await repo.getProfile();
      expect(profile.fullName, fakeRemote.profile.fullName);
      expect(sessionRestored, isTrue);
    });

    test('403 errors are strictly not retried and rethrown immediately', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      int restoreCalls = 0;

      final stubAuth = _StubAuthRepository(
        onRestoreSession: () async {
          restoreCalls++;
          return const AuthUserModel(id: 'doc-1', phone: '+919123456789');
        },
      );

      final repo = DoctorRepository(remoteDataSource: fakeRemote, authRepository: stubAuth);
      fakeRemote.simulatedException = const ApiException(
        statusCode: 403,
        errorCode: 'DOCTOR_SUSPENDED',
        message: 'Doctor account is suspended.',
      );

      expect(
        () => repo.getProfile(),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'DOCTOR_SUSPENDED')),
      );
      expect(restoreCalls, 0);
    });
  });

  group('4. FakeDoctorRemoteDataSource State Machine & Verification Rules', () {
    test('Non-verified doctor cannot redeem shares', () async {
      final now = DateTime.now().toUtc();
      final pendingDoc = DoctorProfileResponse(
        id: 'doc-pending-1',
        userId: 'u-pending',
        phoneNumber: '+919999999999',
        role: 'doctor',
        isActive: true,
        fullName: 'Dr. Pending',
        specialization: 'Surgery',
        medicalRegistrationNumber: 'MCI-PENDING-01',
        medicalCouncilName: 'Karnataka Medical Council',
        qualificationDegrees: 'MBBS',
        yearsOfExperience: 3,
        clinicHospitalAffiliation: 'Clinic',
        verificationStatus: DoctorVerificationStatuses.pending,
        isVerified: false,
        createdAt: now,
        updatedAt: now,
      );

      final fakeRemote = FakeDoctorRemoteDataSource(initialProfile: pendingDoc);

      expect(
        () => fakeRemote.redeemShare(const DoctorShareRedeemRequest(qrToken: 'valid_qr_token_test_123', pin: '1234')),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'DOCTOR_NOT_VERIFIED')),
      );
    });

    test('Token lookup throws SHARE_NOT_FOUND for invalid tokens', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      expect(
        () => fakeRemote.redeemShare(const DoctorShareRedeemRequest(qrToken: 'non_existent_token')),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'SHARE_NOT_FOUND')),
      );
    });

    test('Expired token throws SHARE_EXPIRED', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      expect(
        () => fakeRemote.redeemShare(const DoctorShareRedeemRequest(qrToken: 'expired_qr_token_test_456')),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'SHARE_EXPIRED')),
      );
    });

    test('Revoked token throws SHARE_REVOKED', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      expect(
        () => fakeRemote.redeemShare(const DoctorShareRedeemRequest(qrToken: 'revoked_qr_token_test_789')),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'SHARE_REVOKED')),
      );
    });

    test('Single-use token throws SHARE_ALREADY_REDEEMED upon second redemption attempt', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      // First redemption succeeds
      final res = await fakeRemote.redeemShare(
        const DoctorShareRedeemRequest(qrToken: 'valid_qr_token_test_123', pin: '1234'),
      );
      expect(res.status, 'redeemed');

      // Second redemption fails
      expect(
        () => fakeRemote.redeemShare(
          const DoctorShareRedeemRequest(qrToken: 'valid_qr_token_test_123', pin: '1234'),
        ),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'SHARE_ALREADY_REDEEMED')),
      );
    });

    test('Missing or incorrect PIN throws INVALID_SHARE_PIN', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      // Wrong PIN
      expect(
        () => fakeRemote.redeemShare(
          const DoctorShareRedeemRequest(qrToken: 'valid_qr_token_test_123', pin: '9999'),
        ),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'INVALID_SHARE_PIN')),
      );

      // Missing PIN
      expect(
        () => fakeRemote.redeemShare(
          const DoctorShareRedeemRequest(qrToken: 'valid_qr_token_test_123'),
        ),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'INVALID_SHARE_PIN')),
      );
    });

    test('Suspended doctor cannot update profile', () async {
      final now = DateTime.now().toUtc();
      final suspendedDoc = DoctorProfileResponse(
        id: 'doc-susp-1',
        userId: 'u-susp',
        phoneNumber: '+919999999999',
        role: 'doctor',
        isActive: true,
        fullName: 'Dr. Suspended',
        specialization: 'Surgery',
        medicalRegistrationNumber: 'MCI-SUSP-01',
        medicalCouncilName: 'State Council',
        qualificationDegrees: 'MBBS',
        yearsOfExperience: 5,
        clinicHospitalAffiliation: 'Clinic',
        verificationStatus: DoctorVerificationStatuses.suspended,
        isVerified: false,
        createdAt: now,
        updatedAt: now,
      );

      final fakeRemote = FakeDoctorRemoteDataSource(initialProfile: suspendedDoc);

      expect(
        () => fakeRemote.updateProfile(const DoctorProfileUpdate(yearsOfExperience: 6)),
        throwsA(isA<ApiException>().having((e) => e.errorCode, 'errorCode', 'DOCTOR_SUSPENDED')),
      );
    });
  });

  group('5. Riverpod DoctorNotifier & Concurrent Guard Tests', () {
    test('Prevents duplicate concurrent redemption calls with isRedeeming', () async {
      final fakeRemote = FakeDoctorRemoteDataSource();
      final container = ProviderContainer(
        overrides: [
          doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(doctorProvider.notifier);

      // Trigger first redemption
      final future1 = notifier.redeemShare(qrToken: 'valid_qr_token_test_123', pin: '1234');
      // Trigger immediate second redemption while first is executing
      final future2 = notifier.redeemShare(qrToken: 'valid_qr_token_test_123', pin: '1234');

      final result1 = await future1;
      final result2 = await future2;

      expect(result1, isNotNull);
      expect(result2, isNull, reason: 'Duplicate redemption call while redeeming must return null');
    });
  });

  group('6. Doctor UI Integration Tests', () {
    testWidgets('DoctorProfileScreen renders verification badge, council, and triggers edit dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakeDoctorRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Doctor Clinical Profile'), findsOneWidget);
      expect(find.text('Dr. Rajesh Sharma, MD'), findsOneWidget);
      expect(find.textContaining('MCI-88421-DEL'), findsOneWidget);
      expect(find.text('Medical Council Verification'), findsOneWidget);
      expect(find.text('Delhi Medical Council'), findsOneWidget);
      expect(find.text('VERIFIED'), findsOneWidget);

      // Tap Edit Professional Details
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Edit Professional Details'), findsOneWidget);
      expect(find.textContaining('Council-Verified (Read-Only)'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('DoctorDashboardScreen renders pending verification banner and shared records card', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final now = DateTime.now().toUtc();
      final pendingDoc = DoctorProfileResponse(
        id: 'doc-pending-1',
        userId: 'u-pending',
        phoneNumber: '+919999999999',
        role: 'doctor',
        isActive: true,
        fullName: 'Dr. Anita Desai',
        specialization: 'Pediatrics',
        medicalRegistrationNumber: 'KMC-12345',
        medicalCouncilName: 'Karnataka Medical Council',
        qualificationDegrees: 'MBBS, DCH',
        yearsOfExperience: 8,
        clinicHospitalAffiliation: 'Apollo Clinic',
        verificationStatus: DoctorVerificationStatuses.pending,
        isVerified: false,
        createdAt: now,
        updatedAt: now,
      );

      final fakeRemote = FakeDoctorRemoteDataSource(initialProfile: pendingDoc);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dr. Anita Desai'), findsOneWidget);
      expect(find.text('Verification Pending Review'), findsOneWidget);
      expect(find.text('Scan Patient QR Code'), findsOneWidget);
      expect(find.text('Shared Patient Records'), findsOneWidget);
    });

    testWidgets('DoctorSharedRecordsScreen lists active consultation grants', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakeDoctorRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorSharedRecordsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shared Patient Records'), findsOneWidget);
      expect(find.text('Active DPDP Clinic Consultation Grants'), findsOneWidget);
      expect(find.text('Active 24h Session'), findsOneWidget);
      expect(find.textContaining('Patient:'), findsOneWidget);
    });

    testWidgets('DoctorSharedRecordDetailScreen renders clinical sections and DPDP compliance notice', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakeDoctorRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorSharedRecordDetailScreen(shareId: 'share-default-001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shared Clinical Record'), findsOneWidget);
      expect(find.text('HAMZALI KHAN'), findsOneWidget);
      expect(find.textContaining('India DPDP Act guidelines'), findsOneWidget);
      expect(find.text('Mild Seasonal Asthma'), findsOneWidget);
      expect(find.text('Paracetamol 650mg'), findsOneWidget);
    });

    testWidgets('DoctorQrScannerScreen prompts PIN dialog when PIN is required or invalid', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRemote = FakeDoctorRemoteDataSource();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            doctorRemoteDataSourceProvider.overrideWithValue(fakeRemote),
            authProvider.overrideWith(_FakeDoctorAuthNotifier.new),
          ],
          child: const MaterialApp(
            home: DoctorQrScannerScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Doctor Optical Scanner'), findsOneWidget);
      expect(find.text('Enter 6-Digit PIN'), findsOneWidget);

      // Tap manual PIN button
      await tester.tap(find.text('Enter 6-Digit PIN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Enter Access PIN'), findsOneWidget);
      expect(find.text('Verify PIN'), findsOneWidget);
    });
  });
}
