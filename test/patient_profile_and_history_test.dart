import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';
import 'package:arogyavani/features/auth/data/auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import 'package:arogyavani/features/auth/data/fake_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/models/auth_session_model.dart';
import 'package:arogyavani/features/auth/models/auth_user_model.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import 'package:arogyavani/features/profile/data/api_patient_remote_data_source.dart';
import 'package:arogyavani/features/profile/data/fake_patient_remote_data_source.dart';
import 'package:arogyavani/features/profile/data/patient_repository.dart';
import 'package:arogyavani/features/profile/models/medical_history_model.dart';
import 'package:arogyavani/features/profile/models/patient_profile_model.dart';
import 'package:arogyavani/features/profile/providers/profile_provider.dart';
import 'package:arogyavani/features/profile/views/edit_personal_info_screen.dart';
import 'package:arogyavani/features/profile/views/patient_profile_screen.dart';

/// In-memory fake of FlutterSecureStorage for testing
class _FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _data[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.clear();
  }
}

/// Mock HTTP Adapter for intercepting requests and mocking responses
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

ResponseBody _jsonResponse(dynamic data, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleAccessToken = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.valid-patient-token';
  const sampleRefreshToken = 'patient-refresh-token-xyz';

  late _FakeSecureStorage fakeStorage;
  late TokenStorageService tokenService;

  setUp(() async {
    fakeStorage = _FakeSecureStorage();
    tokenService = TokenStorageService(storage: fakeStorage);
    await tokenService.saveTokens(
      accessToken: sampleAccessToken,
      refreshToken: sampleRefreshToken,
    );
  });

  group('Patient Profile & Medical History Models', () {
    test('PatientProfileModel deserializes full backend response correctly', () {
      final json = {
        'id': 'b883ea5b-6f81-4e4b-97e3-05ec2c6e6189',
        'user_id': 'a112ea5b-6f81-4e4b-97e3-05ec2c6e6189',
        'full_name': 'Ramesh Kumar',
        'date_of_birth': '1985-06-15',
        'gender': 'male',
        'blood_group': 'B+',
        'emergency_contact_name': 'Sita Kumar',
        'emergency_contact_phone': '+919876543210',
        'address_city': 'Bengaluru',
        'address_state': 'Karnataka',
        'address_pincode': '560001',
        'abha_number': '12-3456-7890-1234',
        'abha_address': 'ramesh@abdm',
        'created_at': '2025-01-01T10:00:00Z',
        'updated_at': '2025-01-02T12:00:00Z',
      };

      final model = PatientProfileModel.fromJson(json);

      expect(model.id, equals('b883ea5b-6f81-4e4b-97e3-05ec2c6e6189'));
      expect(model.userId, equals('a112ea5b-6f81-4e4b-97e3-05ec2c6e6189'));
      expect(model.fullName, equals('Ramesh Kumar'));
      expect(model.dateOfBirth, equals(DateTime(1985, 6, 15)));
      expect(model.gender, equals('male'));
      expect(model.bloodGroup, equals('B+'));
      expect(model.emergencyContactName, equals('Sita Kumar'));
      expect(model.emergencyContactPhone, equals('+919876543210'));
      expect(model.addressCity, equals('Bengaluru'));
      expect(model.addressState, equals('Karnataka'));
      expect(model.addressPincode, equals('560001'));
      expect(model.abhaNumber, equals('12-3456-7890-1234'));
      expect(model.abhaAddress, equals('ramesh@abdm'));

      // Convert to domain PatientProfile
      final domain = model.toPatientProfile(
        knownAllergies: ['Penicillin'],
        chronicConditions: ['Hypertension'],
      );
      expect(domain.fullName, equals('Ramesh Kumar'));
      expect(domain.gender, equals('Male'));
      expect(domain.bloodGroup, equals('B+'));
      expect(domain.abhaId, equals('12-3456-7890-1234'));
      expect(domain.knownAllergies, contains('Penicillin'));
      expect(domain.chronicConditions, contains('Hypertension'));
      expect(domain.address, equals('Bengaluru, Karnataka, 560001'));
    });

    test('PatientProfileModel serializes back to JSON correctly', () {
      final model = PatientProfileModel(
        id: 'p-1',
        userId: 'u-1',
        fullName: 'Ramesh K.',
        dateOfBirth: DateTime(1990, 1, 1),
        gender: 'male',
        bloodGroup: 'O+',
      );

      final json = model.toJson();
      expect(json['full_name'], equals('Ramesh K.'));
      expect(json['blood_group'], equals('O+'));
      expect(json['date_of_birth'], equals('1990-01-01'));
      expect(json['gender'], equals('male'));
    });

    test('MedicalHistoryModel deserializes full backend response correctly', () {
      final json = {
        'id': 'med-1234',
        'patient_id': 'pat-5678',
        'category': 'chronic_condition',
        'title': 'Type 2 Diabetes',
        'description': 'Managed with Metformin 500mg BD',
        'severity': 'moderate',
        'onset_date': '2020-03-10',
        'is_active': true,
        'source': 'patient_reported',
        'metadata': {'notes': 'Check HbA1c every 3 months'},
        'created_at': '2025-01-01T10:00:00Z',
        'updated_at': '2025-01-02T12:00:00Z',
      };

      final model = MedicalHistoryModel.fromJson(json);

      expect(model.id, equals('med-1234'));
      expect(model.patientId, equals('pat-5678'));
      expect(model.category, equals('chronic_condition'));
      expect(model.title, equals('Type 2 Diabetes'));
      expect(model.description, equals('Managed with Metformin 500mg BD'));
      expect(model.severity, equals('moderate'));
      expect(model.onsetDate, equals(DateTime(2020, 3, 10)));
      expect(model.isActive, isTrue);
      expect(model.metadata['notes'], equals('Check HbA1c every 3 months'));
    });

    test('MedicalHistoryCreateUpdate formats payload correctly for PUT', () {
      final payload = MedicalHistoryCreateUpdate(
        category: 'allergy',
        title: 'Peanut Allergy',
        description: 'Anaphylactic reaction to trace peanuts',
        severity: 'severe',
        onsetDate: DateTime.utc(2015, 8, 20),
        isActive: true,
      );

      final json = payload.toJson();
      expect(json['category'], equals('allergy'));
      expect(json['title'], equals('Peanut Allergy'));
      expect(json['description'], equals('Anaphylactic reaction to trace peanuts'));
      expect(json['severity'], equals('severe'));
      expect(json['onset_date'], equals('2015-08-20'));
      expect(json['is_active'], isTrue);
    });

    test('MedicalHistoryPatch formats partial update correctly for PATCH', () {
      final patch = MedicalHistoryPatch(
        title: 'Peanut & Tree Nut Allergy',
        isActive: false,
      );

      final json = patch.toJson();
      expect(json['title'], equals('Peanut & Tree Nut Allergy'));
      expect(json['is_active'], isFalse);
      expect(json.containsKey('category'), isFalse);
      expect(json.containsKey('severity'), isFalse);
    });
  });

  group('ApiPatientRemoteDataSource HTTP Contract Verification', () {
    late Dio dio;
    late ApiClient apiClient;
    late ApiPatientRemoteDataSource dataSource;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: ApiConfig.resolveBaseUrl()));
      apiClient = ApiClient(
        tokenProvider: tokenService,
        customDio: dio,
      );
      dataSource = ApiPatientRemoteDataSource(apiClient: apiClient);
    });

    test('getProfile calls GET /api/v1/patient/profile with Bearer token', () async {
      RequestOptions? recordedOptions;

      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        recordedOptions = options;
        return _jsonResponse({
          'id': 'b883ea5b-6f81-4e4b-97e3-05ec2c6e6189',
          'user_id': 'a112ea5b-6f81-4e4b-97e3-05ec2c6e6189',
          'full_name': 'Aarav Sharma',
          'date_of_birth': '1995-04-12',
          'gender': 'male',
          'blood_group': 'O+',
        }, 200);
      });

      final profile = await dataSource.getProfile();

      expect(recordedOptions, isNotNull);
      expect(recordedOptions!.method, equals('GET'));
      expect(recordedOptions!.path, equals('/api/v1/patient/profile'));
      expect(
        recordedOptions!.headers['Authorization'],
        equals('Bearer $sampleAccessToken'),
      );
      // Ensure no apikey / refresh token sent to FastAPI
      expect(recordedOptions!.headers.containsKey('apikey'), isFalse);
      expect(recordedOptions!.headers.containsKey('refresh_token'), isFalse);
      expect(profile.fullName, equals('Aarav Sharma'));
    });

    test('updateProfile calls PATCH /api/v1/patient/profile with body', () async {
      RequestOptions? recordedOptions;

      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        recordedOptions = options;
        return _jsonResponse({
          'id': 'b883ea5b-6f81-4e4b-97e3-05ec2c6e6189',
          'user_id': 'a112ea5b-6f81-4e4b-97e3-05ec2c6e6189',
          'full_name': 'Aarav Updated',
          'date_of_birth': '1995-04-12',
          'gender': 'male',
        }, 200);
      });

      final updated = await dataSource.updateProfile({'full_name': 'Aarav Updated'});

      expect(recordedOptions, isNotNull);
      expect(recordedOptions!.method, equals('PATCH'));
      expect(recordedOptions!.path, equals('/api/v1/patient/profile'));
      expect(recordedOptions!.data, equals({'full_name': 'Aarav Updated'}));
      expect(updated.fullName, equals('Aarav Updated'));
    });

    test('getMedicalHistory returns null on 404 without throwing', () async {
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'error': 'MEDICAL_HISTORY_NOT_FOUND',
          'message': 'No medical history found for patient',
        }, 404);
      });

      final result = await dataSource.getMedicalHistory();
      expect(result, isNull);
    });

    test('getMedicalHistory returns MedicalHistoryModel on 200', () async {
      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        return _jsonResponse({
          'id': 'hist-999',
          'patient_id': 'pat-111',
          'category': 'chronic_condition',
          'title': 'Asthma',
          'is_active': true,
          'metadata': {},
        }, 200);
      });

      final result = await dataSource.getMedicalHistory();
      expect(result, isNotNull);
      expect(result!.title, equals('Asthma'));
    });

    test('createOrReplaceMedicalHistory calls PUT /api/v1/patient/medical-history', () async {
      RequestOptions? recordedOptions;

      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        recordedOptions = options;
        return _jsonResponse({
          'id': 'hist-created-1',
          'patient_id': 'pat-111',
          'category': 'lifestyle',
          'title': 'Regular Exercise',
          'is_active': true,
          'metadata': {},
        }, 200);
      });

      final saved = await dataSource.createOrReplaceMedicalHistory(
        MedicalHistoryCreateUpdate(
          category: 'lifestyle',
          title: 'Regular Exercise',
        ),
      );

      expect(recordedOptions, isNotNull);
      expect(recordedOptions!.method, equals('PUT'));
      expect(recordedOptions!.path, equals('/api/v1/patient/medical-history'));
      expect(saved.title, equals('Regular Exercise'));
    });

    test('patchMedicalHistory calls PATCH /api/v1/patient/medical-history', () async {
      RequestOptions? recordedOptions;

      dio.httpClientAdapter = _MockHttpClientAdapter((options) async {
        recordedOptions = options;
        return _jsonResponse({
          'id': 'hist-created-1',
          'patient_id': 'pat-111',
          'category': 'lifestyle',
          'title': 'Exercise 3x/week',
          'is_active': true,
          'metadata': {},
        }, 200);
      });

      final saved = await dataSource.patchMedicalHistory(
        MedicalHistoryPatch(title: 'Exercise 3x/week'),
      );

      expect(recordedOptions, isNotNull);
      expect(recordedOptions!.method, equals('PATCH'));
      expect(recordedOptions!.path, equals('/api/v1/patient/medical-history'));
      expect(saved.title, equals('Exercise 3x/week'));
    });
  });

  group('PatientRepository & Transparent 401 Session Refresh', () {
    test('retries on 401 after session restore succeeds', () async {
      final fakeRemote = FakePatientRemoteDataSource(
        initialProfile: PatientProfileModel(
          id: 'p-1',
          userId: 'u-1',
          fullName: 'Test Patient',
          dateOfBirth: DateTime(1995, 1, 1),
          gender: 'male',
        ),
      );
      fakeRemote.shouldThrow401 = true;

      var sessionRestoreCalled = 0;
      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          sessionRestoreCalled++;
          // Turn off 401 on remote so the retry succeeds
          fakeRemote.shouldThrow401 = false;
          return const AuthUserModel(
            id: 'u-1',
            phone: '+919876543210',
            role: 'patient',
          );
        },
      );

      final repo = PatientRepository(
        remoteDataSource: fakeRemote,
        authRepository: authRepo,
      );

      final profile = await repo.getProfile();

      expect(sessionRestoreCalled, equals(1));
      expect(profile.fullName, equals('Test Patient'));
    });

    test('rethrows 401 if session restore fails', () async {
      final fakeRemote = FakePatientRemoteDataSource();
      fakeRemote.shouldThrow401 = true;

      final authRepo = _MockAuthRepository(
        onRestoreSession: () async => null, // Session refresh failed
      );

      final repo = PatientRepository(
        remoteDataSource: fakeRemote,
        authRepository: authRepo,
      );

      expect(
        () => repo.getProfile(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('rethrows 403 forbidden without session refresh attempt', () async {
      final fakeRemote = FakePatientRemoteDataSource();
      fakeRemote.shouldThrow403 = true;

      var sessionRestoreCalled = 0;
      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          sessionRestoreCalled++;
          return null;
        },
      );

      final repo = PatientRepository(
        remoteDataSource: fakeRemote,
        authRepository: authRepo,
      );

      expect(
        () => repo.getProfile(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(sessionRestoreCalled, equals(0));
    });
  });

  group('ProfileProvider State Management', () {
    test('in real auth mode, initial profile is null (no default fake data leak)', () {
      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(FakePatientRemoteDataSource()),
        ],
      );
      addTearDown(container.dispose);

      final state = container.read(profileProvider);
      expect(state.patientProfile, isNull);
      expect(state.rawProfileModel, isNull);
      expect(state.medicalHistory, isNull);
      expect(state.isMock, isFalse);
    });

    test('loadPatientProfile populates profile successfully', () async {
      final fakeRemote = FakePatientRemoteDataSource(
        initialProfile: PatientProfileModel(
          id: 'p-100',
          userId: 'u-100',
          fullName: 'Deepak Patel',
          dateOfBirth: DateTime(1990, 5, 20),
          gender: 'male',
          bloodGroup: 'A+',
          emergencyContactName: 'Geeta Patel',
          emergencyContactPhone: '+919988776655',
          abhaNumber: '11-2233-4455-6677',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(profileProvider.notifier);
      final success = await notifier.loadPatientProfile();

      expect(success, isTrue);
      final state = container.read(profileProvider);
      expect(state.patientProfile, isNotNull);
      expect(state.patientProfile!.fullName, equals('Deepak Patel'));
      expect(state.patientProfile!.bloodGroup, equals('A+'));
      expect(state.patientProfile!.emergencyContactName, equals('Geeta Patel'));
      expect(state.profileError, isNull);
    });

    test('loadPatientProfile on 404 sets helpful clinic registration message', () async {
      final fakeRemote = FakePatientRemoteDataSource();
      fakeRemote.currentProfile = null; // triggers 404 in FakePatientRemoteDataSource

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(profileProvider.notifier);
      final success = await notifier.loadPatientProfile();

      expect(success, isFalse);
      final state = container.read(profileProvider);
      expect(state.patientProfile, isNull);
      expect(state.profileError, contains('No patient profile found'));
    });

    test('loadMedicalHistory on 404 cleanly leaves medicalHistory null with no error', () async {
      final fakeRemote = FakePatientRemoteDataSource(
        shouldReturnEmptyHistory: true,
      );

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(profileProvider.notifier);
      final success = await notifier.loadMedicalHistory();

      expect(success, isTrue);
      final state = container.read(profileProvider);
      expect(state.medicalHistory, isNull);
      expect(state.medicalHistoryError, isNull);
    });

    test('saveMedicalHistory creates record and updates state', () async {
      final fakeRemote = FakePatientRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(profileProvider.notifier);
      final success = await notifier.saveMedicalHistory(
        MedicalHistoryCreateUpdate(
          category: 'allergy',
          title: 'Sulfa Drugs',
          severity: 'severe',
        ),
      );

      expect(success, isTrue);
      final state = container.read(profileProvider);
      expect(state.medicalHistory, isNotNull);
      expect(state.medicalHistory!.title, equals('Sulfa Drugs'));
      expect(state.medicalHistory!.category, equals('allergy'));
    });
  });

  group('UI & Widget Integration Tests', () {
    testWidgets('EditPersonalInfoScreen preserves unsaved user input on update failure', (tester) async {
      final fakeRemote = FakePatientRemoteDataSource(
        initialProfile: PatientProfileModel(
          id: 'p-1',
          userId: 'u-1',
          fullName: 'Initial Name',
          dateOfBirth: DateTime(1995, 1, 1),
          gender: 'female',
          bloodGroup: 'B+',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          authRepositoryProvider.overrideWithValue(_MockAuthRepository(
            onRestoreSession: () async => const AuthUserModel(
              id: 'u-1',
              phone: '+919876543210',
              role: 'patient',
            ),
          )),
        ],
      );
      addTearDown(container.dispose);

      // Authenticate session and load initial profile
      await container.read(authProvider.notifier).restoreSession();
      await container.read(profileProvider.notifier).loadPatientProfile();

      // Configure fake to fail on update
      fakeRemote.shouldFailProfile = true;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: EditPersonalInfoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial field values
      expect(find.text('Initial Name'), findsOneWidget);

      // Enter a new name
      final nameFinder = find.widgetWithText(TextFormField, 'Initial Name');
      await tester.enterText(nameFinder, 'Attempted New Name');

      // Enter a valid email so form validation passes
      final emailField = find.ancestor(
        of: find.text('Email Address'),
        matching: find.byType(TextField),
      );
      if (emailField.evaluate().isNotEmpty) {
        await tester.enterText(emailField, 'test@example.com');
      }
      await tester.pumpAndSettle();

      // Tap Save Profile Changes button
      final saveButton = find.text('Save Profile Changes');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Verify that user edits were preserved and not wiped out
      expect(find.text('Attempted New Name'), findsOneWidget);
      // Verify SnackBar or error view appeared
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('PatientProfileScreen shows error view with retry on load failure', (tester) async {
      final fakeRemote = FakePatientRemoteDataSource(
        shouldFailProfile: true,
      );

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      await container.read(profileProvider.notifier).loadPatientProfile();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: PatientProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify error screen is displayed
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);

      // Fix failure condition and tap retry
      fakeRemote.shouldFailProfile = false;
      fakeRemote.currentProfile = PatientProfileModel(
        id: 'p-retried',
        userId: 'u-retried',
        fullName: 'Retried Patient',
        dateOfBirth: DateTime(1992, 3, 15),
        gender: 'male',
      );

      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      // Should now show profile screen with patient name
      expect(find.text('Retried Patient'), findsOneWidget);
    });

    testWidgets('Medical History dialog validates required title and saves successfully', (tester) async {
      final fakeRemote = FakePatientRemoteDataSource(
        initialProfile: PatientProfileModel(
          id: 'p-1',
          userId: 'u-1',
          fullName: 'Suresh Raina',
          dateOfBirth: DateTime(1986, 11, 27),
          gender: 'male',
        ),
        shouldReturnEmptyHistory: true,
      );

      final container = ProviderContainer(
        overrides: [
          patientRemoteDataSourceProvider.overrideWithValue(fakeRemote),
        ],
      );
      addTearDown(container.dispose);

      await container.read(profileProvider.notifier).loadPatientProfile();
      await container.read(profileProvider.notifier).loadMedicalHistory();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: PatientProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find "Add Entry" button and tap it
      final addEntryButton = find.text('Add Entry');
      expect(addEntryButton, findsOneWidget);
      await tester.tap(addEntryButton);
      await tester.pumpAndSettle();

      // Dialog should be visible
      expect(find.text('Add Medical History'), findsOneWidget);

      // Try tapping Save without entering title -> validation error
      final saveButton = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text('Please enter a title or condition name'), findsOneWidget);

      // Enter a valid title
      final titleInput = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText?.contains('Hypertension') == true,
      );
      await tester.enterText(titleInput, 'Seasonal Allergic Rhinitis');
      await tester.pumpAndSettle();

      // Tap Save
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Dialog should dismiss and record appear on screen
      expect(find.text('Add Medical History'), findsNothing);
      expect(find.text('Seasonal Allergic Rhinitis'), findsOneWidget);
    });
  });
}

/// Simple mock AuthRepository for testing retry behaviors
class _MockAuthRepository implements AuthRepository {
  @override
  final AuthRemoteDataSource remoteDataSource;
  @override
  final TokenStorageService tokenStorage;
  final Future<AuthUserModel?> Function()? onRestoreSession;

  _MockAuthRepository({
    this.onRestoreSession,
    AuthRemoteDataSource? remoteDataSource,
    TokenStorageService? tokenStorage,
  })  : remoteDataSource = remoteDataSource ?? FakeAuthRemoteDataSource(),
        tokenStorage = tokenStorage ?? TokenStorageService(storage: _FakeSecureStorage());

  @override
  Future<AuthUserModel?> restoreSession() async {
    if (onRestoreSession != null) {
      return onRestoreSession!();
    }
    return null;
  }

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<AuthSessionModel> verifyOtp(String phone, String otp) async {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthSessionModel> refreshSession(String refreshToken) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> hasStoredSession() async => true;

  @override
  Future<AuthSessionModel> authenticateShowcase({required String role}) async {
    throw UnimplementedError();
  }
}
