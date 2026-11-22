import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';
import 'package:arogyavani/features/auth/data/auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import 'package:arogyavani/features/auth/data/fake_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/models/auth_session_model.dart';
import 'package:arogyavani/features/auth/models/auth_user_model.dart';
import 'package:arogyavani/features/records/data/api_document_remote_data_source.dart';
import 'package:arogyavani/features/records/data/document_repository.dart';
import 'package:arogyavani/features/records/data/fake_document_remote_data_source.dart';
import 'package:arogyavani/features/records/models/api_document_model.dart';
import 'package:arogyavani/features/records/models/medical_record_model.dart';
import 'package:arogyavani/features/records/providers/medical_records_provider.dart';
import 'package:arogyavani/features/records/services/document_file_service.dart';
import 'package:arogyavani/features/records/views/document_preview_screen.dart';
import 'package:arogyavani/features/records/views/medical_records_dashboard_screen.dart';
import 'package:arogyavani/features/records/widgets/document_item_card.dart';

class _StaticTokenProvider implements AuthTokenProvider {
  final String? token;
  const _StaticTokenProvider(this.token);

  @override
  Future<String?> getAccessToken() async => token;
}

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

/// Mock AuthRepository for simulating session restoration and transparent refresh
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Medical Documents Models & Serialization Tests', () {
    test('ApiMedicalDocument deserializes full backend response correctly', () {
      final json = {
        'id': 'd0000000-0000-0000-0000-000000000001',
        'patient_id': 'p0000000-0000-0000-0000-000000000001',
        'consultation_id': 'c0000000-0000-0000-0000-000000000001',
        'document_category': 'prescription',
        'title': 'Cardiology Consultation Prescription',
        'original_filename': 'prescription_cardio_2025.pdf',
        'file_size_bytes': 2048576,
        'mime_type': 'application/pdf',
        'document_date': '2025-05-12',
        'issuing_facility_or_doctor': 'Dr. Rajesh Sharma, MD',
        'ocr_status': 'completed',
        'ocr_confidence': 0.96,
        'created_at': '2025-05-12T10:30:00Z',
        'updated_at': '2025-05-12T10:35:00Z',
      };

      final doc = ApiMedicalDocument.fromJson(json);

      expect(doc.id, 'd0000000-0000-0000-0000-000000000001');
      expect(doc.patientId, 'p0000000-0000-0000-0000-000000000001');
      expect(doc.consultationId, 'c0000000-0000-0000-0000-000000000001');
      expect(doc.documentCategory, 'prescription');
      expect(doc.title, 'Cardiology Consultation Prescription');
      expect(doc.originalFilename, 'prescription_cardio_2025.pdf');
      expect(doc.fileSizeBytes, 2048576);
      expect(doc.mimeType, 'application/pdf');
      expect(doc.documentDate, DateTime(2025, 5, 12));
      expect(doc.issuingFacilityOrDoctor, 'Dr. Rajesh Sharma, MD');
      expect(doc.ocrStatus, 'completed');
      expect(doc.ocrConfidence, 0.96);
      expect(doc.formattedFileSize, '2.0 MB');
    });

    test('ApiMedicalDocument never includes or assumes storage_path', () {
      final json = {
        'id': 'd0000000-0000-0000-0000-000000000002',
        'patient_id': 'p0000000-0000-0000-0000-000000000001',
        'document_category': 'lab_report',
        'title': 'CBC Report',
        'original_filename': 'cbc.pdf',
        'file_size_bytes': 102400,
        'mime_type': 'application/pdf',
        'ocr_status': 'pending',
      };

      final doc = ApiMedicalDocument.fromJson(json);
      final serialized = doc.toJson();

      expect(serialized.containsKey('storage_path'), isFalse);
    });

    test('ApiMedicalDocument maps correctly to UI MedicalDocument via toMedicalDocument()', () {
      final doc = ApiMedicalDocument(
        id: 'doc-ui-test-1',
        patientId: 'pat-1',
        documentCategory: 'lab_report',
        title: 'Complete Blood Count (CBC)',
        originalFilename: 'cbc_report.pdf',
        fileSizeBytes: 1048576,
        mimeType: 'application/pdf',
        documentDate: DateTime(2025, 3, 1),
        issuingFacilityOrDoctor: 'Thyrocare Labs',
      );

      final uiModel = doc.toMedicalDocument();

      expect(uiModel.id, 'doc-ui-test-1');
      expect(uiModel.title, 'Complete Blood Count (CBC)');
      expect(uiModel.category, DocumentCategory.labReport);
      expect(uiModel.fileType, 'PDF');
      expect(uiModel.fileSize, '1.0 MB');
      expect(uiModel.doctorOrLab, 'Thyrocare Labs');
    });

    test('ApiMedicalDocumentList deserializes pagination and item array', () {
      final json = {
        'items': [
          {
            'id': 'doc-1',
            'patient_id': 'pat-1',
            'document_category': 'prescription',
            'title': 'Prescription 1',
            'original_filename': 'p1.jpg',
            'file_size_bytes': 500000,
            'mime_type': 'image/jpeg',
            'ocr_status': 'completed',
          },
          {
            'id': 'doc-2',
            'patient_id': 'pat-1',
            'document_category': 'other',
            'title': 'Insurance Card',
            'original_filename': 'card.png',
            'file_size_bytes': 800000,
            'mime_type': 'image/png',
            'ocr_status': 'completed',
          },
        ],
        'total': 2,
        'skip': 0,
        'limit': 20,
      };

      final list = ApiMedicalDocumentList.fromJson(json);

      expect(list.total, 2);
      expect(list.skip, 0);
      expect(list.limit, 20);
      expect(list.items.length, 2);
      expect(list.items.first.id, 'doc-1');
      expect(list.items.last.title, 'Insurance Card');
    });

    test('ApiMedicalDocumentDownload deserializes signed download URL and expiry', () {
      final json = {
        'document_id': 'doc-download-1',
        'title': 'Knee MRI Scan',
        'original_filename': 'mri.png',
        'mime_type': 'image/png',
        'download_url': 'https://supabase.co/storage/v1/object/sign/docs/mri.png?token=exp999',
        'expires_in_seconds': 3600,
        'expires_at': '2025-05-12T11:30:00Z',
      };

      final download = ApiMedicalDocumentDownload.fromJson(json);

      expect(download.documentId, 'doc-download-1');
      expect(download.title, 'Knee MRI Scan');
      expect(download.downloadUrl, contains('token=exp999'));
      expect(download.expiresInSeconds, 3600);
    });

    test('ApiMedicalDocumentDelete deserializes delete confirmation', () {
      final json = {
        'status': 'deleted',
        'message': 'Document permanently deleted from vault.',
        'document_id': 'doc-delete-1',
      };

      final del = ApiMedicalDocumentDelete.fromJson(json);

      expect(del.status, 'deleted');
      expect(del.message, 'Document permanently deleted from vault.');
      expect(del.documentId, 'doc-delete-1');
    });
  });

  group('Pre-Upload Validation Tests (DocumentFileService)', () {
    test('Empty file bytes throws 400 EMPTY_FILE', () {
      expect(
        () => DocumentFileService.validatePreUpload(
          bytes: Uint8List(0),
          filename: 'empty.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(isA<ApiException>().having(
          (e) => e.statusCode == 400 && e.errorCode == 'EMPTY_FILE',
          'is empty file error',
          isTrue,
        )),
      );
    });

    test('File exceeding 10 MB limit throws 413 FILE_TOO_LARGE', () {
      final oversizedBytes = Uint8List(DocumentFileService.maxDocumentUploadBytes + 1);

      expect(
        () => DocumentFileService.validatePreUpload(
          bytes: oversizedBytes,
          filename: 'huge_scan.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(isA<ApiException>().having(
          (e) => e.statusCode == 413 && e.errorCode == 'FILE_TOO_LARGE',
          'is file too large error',
          isTrue,
        )),
      );
    });

    test('File within 10 MB limit passes validation', () {
      final sample = DocumentFileService.createSampleFile(
        filename: 'valid_report.pdf',
        mimeType: 'application/pdf',
      );

      expect(
        () => DocumentFileService.validatePreUpload(
          bytes: sample.bytes,
          filename: 'valid_report.pdf',
          mimeType: 'application/pdf',
        ),
        returnsNormally,
      );
    });

    test('Unsupported file extension or MIME throws 400 error', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);

      expect(
        () => DocumentFileService.validatePreUpload(
          bytes: bytes,
          filename: 'malicious.exe',
          mimeType: 'application/octet-stream',
        ),
        throwsA(isA<ApiException>().having(
          (e) => e.statusCode == 400,
          'is 400 bad request',
          isTrue,
        )),
      );
    });

    test('Sample generators create valid magic bytes for PDF, JPG, and PNG', () {
      final pdfSample = DocumentFileService.createSampleFile(
        filename: 'report.pdf',
        mimeType: ApiDocumentMimeTypes.pdf,
      );
      final jpgSample = DocumentFileService.createSampleFile(
        filename: 'photo.jpg',
        mimeType: ApiDocumentMimeTypes.jpeg,
      );
      final pngSample = DocumentFileService.createSampleFile(
        filename: 'scan.png',
        mimeType: ApiDocumentMimeTypes.png,
      );

      // PDF begins with %PDF-
      expect(String.fromCharCodes(pdfSample.bytes.sublist(0, 5)), '%PDF-');
      // JPG begins with 0xFF, 0xD8, 0xFF
      expect(jpgSample.bytes[0], 0xFF);
      expect(jpgSample.bytes[1], 0xD8);
      expect(jpgSample.bytes[2], 0xFF);
      // PNG begins with 0x89, 'P', 'N', 'G'
      expect(pngSample.bytes[0], 0x89);
      expect(pngSample.bytes[1], 0x50);
      expect(pngSample.bytes[2], 0x4E);
      expect(pngSample.bytes[3], 0x47);
    });
  });

  group('ApiDocumentRemoteDataSource HTTP Contract Verification', () {
    late ApiClient apiClient;
    late ApiDocumentRemoteDataSource remoteDataSource;
    late Map<String, dynamic> lastRequestInfo;

    setUp(() {
      lastRequestInfo = {};
      final adapter = _MockHttpClientAdapter((options) async {
        lastRequestInfo['path'] = options.path;
        lastRequestInfo['method'] = options.method;
        lastRequestInfo['headers'] = options.headers;
        lastRequestInfo['data'] = options.data;
        lastRequestInfo['queryParameters'] = options.queryParameters;

        if (options.path == '/api/v1/patient/documents' && options.method == 'POST') {
          return ResponseBody.fromString(
            jsonEncode({
              'id': 'doc-uploaded-999',
              'patient_id': 'pat-111',
              'document_category': 'lab_report',
              'title': 'Blood Glucose Test',
              'original_filename': 'glucose.pdf',
              'file_size_bytes': 1024,
              'mime_type': 'application/pdf',
              'document_date': '2025-06-01',
              'issuing_facility_or_doctor': 'Apollo Hospital',
              'ocr_status': 'completed',
              'created_at': '2025-06-01T12:00:00Z',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/api/v1/patient/documents' && options.method == 'GET') {
          return ResponseBody.fromString(
            jsonEncode({
              'items': [
                {
                  'id': 'doc-list-1',
                  'patient_id': 'pat-111',
                  'document_category': 'prescription',
                  'title': 'Prescription 1',
                  'original_filename': 'p1.pdf',
                  'file_size_bytes': 2048,
                  'mime_type': 'application/pdf',
                  'ocr_status': 'completed',
                }
              ],
              'total': 1,
              'skip': options.queryParameters['skip'] ?? 0,
              'limit': options.queryParameters['limit'] ?? 20,
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/api/v1/patient/documents/doc-download-123/download') {
          return ResponseBody.fromString(
            jsonEncode({
              'document_id': 'doc-download-123',
              'title': 'Blood Test',
              'original_filename': 'blood.pdf',
              'mime_type': 'application/pdf',
              'download_url': 'https://vault.mediassist.in/sign/doc-download-123?token=secret',
              'expires_in_seconds': 1800,
              'expires_at': '2025-06-01T12:30:00Z',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/api/v1/patient/documents/doc-del-123' && options.method == 'DELETE') {
          return ResponseBody.fromString(
            jsonEncode({
              'status': 'deleted',
              'message': 'Document deleted successfully.',
              'document_id': 'doc-del-123',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        return ResponseBody.fromString('{"error": "Not Found"}', 404);
      });

      apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('jwt-test-patient-token'),
        httpClientAdapter: adapter,
      );

      remoteDataSource = ApiDocumentRemoteDataSource(apiClient: apiClient);
    });

    test('uploadDocument sends multipart POST with Bearer token and correct fields', () async {
      final samplePdf = DocumentFileService.createSampleFile(
        filename: 'glucose.pdf',
        mimeType: 'application/pdf',
      );

      final result = await remoteDataSource.uploadDocument(
        fileBytes: samplePdf.bytes,
        filename: 'glucose.pdf',
        mimeType: 'application/pdf',
        category: 'lab_report',
        title: 'Blood Glucose Test',
        documentDate: DateTime(2025, 6, 1),
        issuingFacilityOrDoctor: 'Apollo Hospital',
      );

      expect(result.id, 'doc-uploaded-999');
      expect(result.title, 'Blood Glucose Test');
      expect(lastRequestInfo['path'], '/api/v1/patient/documents');
      expect(lastRequestInfo['method'], 'POST');

      // Verify Authorization Header contains Bearer token
      final headers = lastRequestInfo['headers'] as Map<String, dynamic>;
      expect(headers['Authorization'], 'Bearer jwt-test-patient-token');
      // Supabase anon key or refresh token is NEVER sent to backend
      expect(headers.containsKey('apikey'), isFalse);

      // Verify FormData
      final data = lastRequestInfo['data'];
      expect(data, isA<FormData>());
      final formData = data as FormData;
      expect(formData.files.any((f) => f.key == 'file'), isTrue);
      expect(formData.fields.any((f) => f.key == 'document_category' && f.value == 'lab_report'), isTrue);
      expect(formData.fields.any((f) => f.key == 'title' && f.value == 'Blood Glucose Test'), isTrue);
      expect(formData.fields.any((f) => f.key == 'document_date' && f.value == '2025-06-01'), isTrue);
      expect(formData.fields.any((f) => f.key == 'issuing_facility_or_doctor' && f.value == 'Apollo Hospital'), isTrue);
    });

    test('listDocuments sends pagination query parameters', () async {
      final list = await remoteDataSource.listDocuments(skip: 10, limit: 15, category: 'prescription');

      expect(list.total, 1);
      expect(lastRequestInfo['path'], '/api/v1/patient/documents');
      expect(lastRequestInfo['queryParameters']['skip'], 10);
      expect(lastRequestInfo['queryParameters']['limit'], 15);
      expect(lastRequestInfo['queryParameters']['category'], 'prescription');
    });

    test('getDownloadUrl requests signed download URL', () async {
      final download = await remoteDataSource.getDownloadUrl('doc-download-123');

      expect(download.documentId, 'doc-download-123');
      expect(download.downloadUrl, contains('token=secret'));
      expect(download.expiresInSeconds, 1800);
      expect(lastRequestInfo['path'], '/api/v1/patient/documents/doc-download-123/download');
    });

    test('deleteDocument calls DELETE endpoint', () async {
      final del = await remoteDataSource.deleteDocument('doc-del-123');

      expect(del.status, 'deleted');
      expect(del.documentId, 'doc-del-123');
      expect(lastRequestInfo['path'], '/api/v1/patient/documents/doc-del-123');
      expect(lastRequestInfo['method'], 'DELETE');
    });
  });

  group('DocumentRepository & Transparent 401 Session Handling', () {
    late FakeDocumentRemoteDataSource fakeDataSource;

    setUp(() {
      fakeDataSource = FakeDocumentRemoteDataSource();
    });

    test('retries document operation after transparent 401 session restore', () async {
      fakeDataSource.shouldThrow401 = true;

      var sessionRestoreCalled = 0;
      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          sessionRestoreCalled++;
          // Turn off 401 on remote so the retry succeeds
          fakeDataSource.shouldThrow401 = false;
          return const AuthUserModel(
            id: 'u-1',
            phone: '+919876543210',
            role: 'patient',
          );
        },
      );

      final repo = DocumentRepository(
        remoteDataSource: fakeDataSource,
        authRepository: authRepo,
      );

      final docs = await repo.listDocuments();

      expect(sessionRestoreCalled, equals(1));
      expect(docs.items, isNotEmpty);
      expect(fakeDataSource.shouldThrow401, isFalse);
    });

    test('rethrows 401 when session restore fails', () async {
      fakeDataSource.shouldThrow401 = true;
      final authRepo = _MockAuthRepository(
        onRestoreSession: () async => null,
      );

      final repo = DocumentRepository(
        remoteDataSource: fakeDataSource,
        authRepository: authRepo,
      );

      expect(
        () => repo.listDocuments(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('rethrows 403 forbidden without session refresh attempt', () async {
      fakeDataSource.shouldThrow403 = true;

      var sessionRestoreCalled = 0;
      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          sessionRestoreCalled++;
          return null;
        },
      );

      final repo = DocumentRepository(
        remoteDataSource: fakeDataSource,
        authRepository: authRepo,
      );

      expect(
        () => repo.listDocuments(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(sessionRestoreCalled, equals(0));
    });
  });

  group('MedicalRecordsNotifier Riverpod State Management', () {
    late FakeDocumentRemoteDataSource fakeDataSource;
    late ProviderContainer container;

    setUp(() {
      fakeDataSource = FakeDocumentRemoteDataSource();
      container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(fakeDataSource),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('loadDocuments populates apiDocuments and UI documents', () async {
      final notifier = container.read(medicalRecordsProvider.notifier);

      // Trigger loadDocuments with force = true
      await notifier.loadDocuments(force: true);

      final state = container.read(medicalRecordsProvider);
      expect(state.isLoadingDocuments, isFalse);
      expect(state.documentsError, isNull);
      expect(state.apiDocuments, isNotEmpty);
      expect(state.uploadedDocuments, isNotEmpty);
      expect(state.uploadedDocuments.first.id, state.apiDocuments.first.id);
    });

    test('loadDocuments handles error gracefully', () async {
      fakeDataSource.shouldFailList = true;
      final notifier = container.read(medicalRecordsProvider.notifier);

      await notifier.loadDocuments(force: true);

      final state = container.read(medicalRecordsProvider);
      expect(state.isLoadingDocuments, isFalse);
      expect(state.documentsError, isNotNull);
    });

    test('uploadDraftDocument uploads draft, updates documents list, and clears draft', () async {
      final notifier = container.read(medicalRecordsProvider.notifier);
      final sample = DocumentFileService.createSampleFile(
        filename: 'my_new_lab.pdf',
        mimeType: 'application/pdf',
      );

      notifier.setDraftFile(sample);
      notifier.setDraftTitle('My New Lab Report');
      notifier.setDraftCategory(DocumentCategory.labReport);
      notifier.setDraftDoctor('Dr. Sharma');
      notifier.setDraftHospital('City Clinic');

      final success = await notifier.uploadDraftDocument();

      expect(success, isTrue);
      final state = container.read(medicalRecordsProvider);
      expect(state.isUploading, isFalse);
      expect(state.uploadError, isNull);
      expect(state.apiDocuments.any((d) => d.title == 'My New Lab Report'), isTrue);
      // Draft is cleared after successful upload
      expect(state.uploadDraft.fileName, isEmpty);
    });

    test('uploadDraftDocument failure preserves draft in state for user to retry', () async {
      fakeDataSource.shouldFailUpload = true;
      final notifier = container.read(medicalRecordsProvider.notifier);
      final sample = DocumentFileService.createSampleFile(
        filename: 'unhappy_upload.pdf',
        mimeType: 'application/pdf',
      );

      notifier.setDraftFile(sample);
      notifier.setDraftTitle('Important Lab');

      final success = await notifier.uploadDraftDocument();

      expect(success, isFalse);
      final state = container.read(medicalRecordsProvider);
      expect(state.isUploading, isFalse);
      expect(state.uploadError, isNotNull);
      // User input is preserved
      expect(state.uploadDraft.title, 'Important Lab');
      expect(state.uploadDraft.fileName, 'unhappy_upload.pdf');
    });

    test('deleteDocument removes document from state', () async {
      final notifier = container.read(medicalRecordsProvider.notifier);
      await notifier.loadDocuments(force: true);

      final initialCount = container.read(medicalRecordsProvider).apiDocuments.length;
      final firstDocId = container.read(medicalRecordsProvider).apiDocuments.first.id;

      final success = await notifier.deleteDocument(firstDocId);

      expect(success, isTrue);
      final state = container.read(medicalRecordsProvider);
      expect(state.apiDocuments.length, initialCount - 1);
      expect(state.apiDocuments.any((d) => d.id == firstDocId), isFalse);
    });

    test('getDownloadUrl returns valid download URL info', () async {
      final notifier = container.read(medicalRecordsProvider.notifier);
      await notifier.loadDocuments(force: true);
      final firstDocId = container.read(medicalRecordsProvider).apiDocuments.first.id;

      final download = await notifier.getDownloadUrl(firstDocId);

      expect(download, isNotNull);
      expect(download!.documentId, firstDocId);
      expect(download.downloadUrl, contains('sign'));
    });
  });

  group('UI & Widget Integration Tests', () {
    late FakeDocumentRemoteDataSource fakeDataSource;

    setUp(() {
      fakeDataSource = FakeDocumentRemoteDataSource();
    });

    testWidgets('DocumentPreviewScreen displays save button and uploads draft', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(fakeDataSource),
        ],
      );

      final notifier = container.read(medicalRecordsProvider.notifier);
      final sample = DocumentFileService.createSampleFile(
        filename: 'prescription_scan.pdf',
        mimeType: 'application/pdf',
      );
      notifier.setDraftFile(sample);
      notifier.setDraftTitle('Consultation Prescription');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: DocumentPreviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Document Preview & Category'), findsOneWidget);
      expect(find.text('Save to Health Records'), findsOneWidget);

      // Tap save button
      await tester.tap(find.text('Save to Health Records'));
      await tester.pump();

      // Verify that after save completes successfully, snackbar shows
      await tester.pumpAndSettle();
      expect(find.text('Document successfully saved to MediAssist Health Vault!'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });

    testWidgets('DocumentPreviewScreen preserves user input on upload error', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      fakeDataSource.shouldFailUpload = true;

      final container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(fakeDataSource),
        ],
      );

      final notifier = container.read(medicalRecordsProvider.notifier);
      final sample = DocumentFileService.createSampleFile(
        filename: 'failed_report.pdf',
        mimeType: 'application/pdf',
      );
      notifier.setDraftFile(sample);
      notifier.setDraftTitle('Unsaved Diagnostic Test');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: DocumentPreviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Save
      await tester.tap(find.text('Save to Health Records'));
      await tester.pumpAndSettle();

      // Error message shown in snackbar
      expect(find.textContaining('Internal error while uploading'), findsOneWidget);

      // Verify input textfield still contains 'Unsaved Diagnostic Test'
      expect(find.text('Unsaved Diagnostic Test'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });

    testWidgets('MedicalRecordsDashboardScreen renders documents and shows delete confirmation dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(fakeDataSource),
        ],
      );

      // Load documents and switch category to Uploaded Docs
      await container.read(medicalRecordsProvider.notifier).loadDocuments(force: true);
      container.read(medicalRecordsProvider.notifier).setSelectedCategory('Uploaded Docs');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: MedicalRecordsDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify document item cards rendered
      expect(find.byType(DocumentItemCard), findsWidgets);

      // Find delete button on first document item card
      final deleteIcon = find.byIcon(Icons.delete_outline_rounded).first;
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      // Verify AlertDialog is visible
      expect(find.text('Delete Document'), findsOneWidget);
      expect(find.textContaining('permanently delete'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      // Tap Cancel: modal closes without deleting
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Document'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });

    testWidgets('MedicalRecordsDashboardScreen displays empty state when no documents exist', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Empty data source
      final emptyDataSource = FakeDocumentRemoteDataSource(initialDocuments: []);

      final container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(emptyDataSource),
        ],
      );

      // Set category to Uploaded Docs and load from empty source
      container.read(medicalRecordsProvider.notifier).setSelectedCategory('Uploaded Docs');
      await container.read(medicalRecordsProvider.notifier).loadDocuments(force: true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: MedicalRecordsDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Documents Uploaded Yet'), findsOneWidget);
      expect(find.textContaining('Upload your lab reports, prescriptions'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });

    testWidgets('MedicalRecordsDashboardScreen shows error banner with retry button on failure', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      fakeDataSource.shouldFailList = true;

      final container = ProviderContainer(
        overrides: [
          documentRemoteDataSourceProvider.overrideWithValue(fakeDataSource),
        ],
      );

      // Switch to 'Uploaded Docs' and trigger load error
      container.read(medicalRecordsProvider.notifier).setSelectedCategory('Uploaded Docs');
      await container.read(medicalRecordsProvider.notifier).loadDocuments(force: true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: MedicalRecordsDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try Again'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
  });
}
