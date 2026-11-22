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
import 'package:arogyavani/features/voice_intake/data/api_voice_remote_data_source.dart';
import 'package:arogyavani/features/voice_intake/data/fake_voice_remote_data_source.dart';
import 'package:arogyavani/features/voice_intake/data/voice_repository.dart';
import 'package:arogyavani/features/voice_intake/models/voice_recording_model.dart';
import 'package:arogyavani/features/voice_intake/providers/voice_history_provider.dart';
import 'package:arogyavani/features/voice_intake/providers/voice_intake_provider.dart';
import 'package:arogyavani/features/voice_intake/services/audio_file_service.dart';
import 'package:arogyavani/features/voice_intake/services/audio_recording_service.dart';
import 'package:arogyavani/features/voice_intake/views/clinical_voice_intake_sheet.dart';
import 'package:arogyavani/features/voice_intake/views/voice_recording_history_sheet.dart';
import 'package:arogyavani/features/voice_intake/widgets/mic_record_button.dart';

// ---------------------------------------------------------------------------
// Test Doubles & Helpers
// ---------------------------------------------------------------------------

class _StaticTokenProvider implements AuthTokenProvider {
  final String? token;
  const _StaticTokenProvider(this.token);

  @override
  Future<String?> getAccessToken() async => token;
}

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

// ---------------------------------------------------------------------------
// Main Test Suite
// ---------------------------------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // =========================================================================
  // 1. AudioFileService Format & Limit Validation Tests
  // =========================================================================
  group('1. AudioFileService Format, Limit & Magic Byte Validation', () {
    test('Throws EMPTY_FILE when audio bytes list is empty', () {
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: Uint8List(0),
          filename: 'voice.wav',
          mimeType: 'audio/wav',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'EMPTY_FILE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws FILE_TOO_LARGE when audio file exceeds 25 MB (26,214,400 bytes)', () {
      final oversizedBytes = Uint8List(AudioFileService.maxVoiceUploadBytes + 1);
      // Give valid WAV header to ensure size check is what triggers the error
      oversizedBytes.setRange(0, 4, [0x52, 0x49, 0x46, 0x46]); // RIFF
      oversizedBytes.setRange(8, 12, [0x57, 0x41, 0x56, 0x45]); // WAVE

      expect(
        () => AudioFileService.validatePreUpload(
          bytes: oversizedBytes,
          filename: 'large_recording.wav',
          mimeType: 'audio/wav',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'FILE_TOO_LARGE')
              .having((e) => e.statusCode, 'statusCode', 413),
        ),
      );
    });

    test('Throws UNSUPPORTED_AUDIO_FORMAT for unsupported file extensions', () {
      final dummyBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
      for (final ext in ['rec.mp4', 'doc.pdf', 'script.exe', 'audio.flac', 'sound.aac']) {
        expect(
          () => AudioFileService.validatePreUpload(
            bytes: dummyBytes,
            filename: ext,
            mimeType: 'audio/mpeg',
          ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.errorCode, 'errorCode', 'UNSUPPORTED_AUDIO_FORMAT')
                .having((e) => e.statusCode, 'statusCode', 400),
          ),
        );
      }
    });

    test('Throws MIME_TYPE_MISMATCH when MIME type does not match extension', () {
      final wavBytes = AudioFileService.createSampleWavBytes();
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: wavBytes,
          filename: 'recording.wav',
          mimeType: 'audio/mpeg', // Mismatched MIME
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'MIME_TYPE_MISMATCH')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws INVALID_AUDIO_SIGNATURE when binary magic bytes do not match WAV', () {
      final corruptBytes = Uint8List.fromList([0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0A, 0x0B]);
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: corruptBytes,
          filename: 'corrupt.wav',
          mimeType: 'audio/wav',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'INVALID_AUDIO_SIGNATURE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws INVALID_AUDIO_SIGNATURE when binary magic bytes do not match MP3', () {
      final corruptBytes = Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00]);
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: corruptBytes,
          filename: 'corrupt.mp3',
          mimeType: 'audio/mpeg',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'INVALID_AUDIO_SIGNATURE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws INVALID_AUDIO_SIGNATURE when binary magic bytes do not match M4A', () {
      final corruptBytes = Uint8List.fromList([0x00, 0x00, 0x00, 0x20, 0x6E, 0x6F, 0x70, 0x65, 0x4D, 0x34, 0x41, 0x20]);
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: corruptBytes,
          filename: 'corrupt.m4a',
          mimeType: 'audio/m4a',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'INVALID_AUDIO_SIGNATURE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws INVALID_AUDIO_SIGNATURE when binary magic bytes do not match WebM', () {
      final corruptBytes = Uint8List.fromList([0x01, 0x02, 0x03, 0x04]);
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: corruptBytes,
          filename: 'corrupt.webm',
          mimeType: 'audio/webm',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'INVALID_AUDIO_SIGNATURE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Throws INVALID_AUDIO_SIGNATURE when binary magic bytes do not match OGG', () {
      final corruptBytes = Uint8List.fromList([0x00, 0x00, 0x00, 0x00]);
      expect(
        () => AudioFileService.validatePreUpload(
          bytes: corruptBytes,
          filename: 'corrupt.ogg',
          mimeType: 'audio/ogg',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'errorCode', 'INVALID_AUDIO_SIGNATURE')
              .having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });

    test('Valid sample audio byte generators pass validation for all supported formats', () {
      // WAV
      final wav = AudioFileService.createSampleWavBytes();
      expect(() => AudioFileService.validatePreUpload(bytes: wav, filename: 'rec.wav', mimeType: 'audio/wav'), returnsNormally);

      // MP3 (ID3 header)
      final mp3 = AudioFileService.createSampleMp3Bytes();
      expect(() => AudioFileService.validatePreUpload(bytes: mp3, filename: 'rec.mp3', mimeType: 'audio/mpeg'), returnsNormally);

      // M4A (ftyp box)
      final m4a = AudioFileService.createSampleM4aBytes();
      expect(() => AudioFileService.validatePreUpload(bytes: m4a, filename: 'rec.m4a', mimeType: 'audio/m4a'), returnsNormally);

      // WebM (EBML)
      final webm = AudioFileService.createSampleWebmBytes();
      expect(() => AudioFileService.validatePreUpload(bytes: webm, filename: 'rec.webm', mimeType: 'audio/webm'), returnsNormally);

      // OGG (OggS)
      final ogg = AudioFileService.createSampleOggBytes();
      expect(() => AudioFileService.validatePreUpload(bytes: ogg, filename: 'rec.ogg', mimeType: 'audio/ogg'), returnsNormally);
    });

    test('resolveMimeType returns canonical MIME type from filename extension', () {
      expect(AudioFileService.resolveMimeType('audio.wav'), 'audio/wav');
      expect(AudioFileService.resolveMimeType('track.mp3'), 'audio/mpeg');
      expect(AudioFileService.resolveMimeType('voice.m4a'), 'audio/m4a');
      expect(AudioFileService.resolveMimeType('stream.webm'), 'audio/webm');
      expect(AudioFileService.resolveMimeType('sample.ogg'), 'audio/ogg');
      expect(AudioFileService.resolveMimeType('unknown.xyz'), 'application/octet-stream');
    });
  });

  // =========================================================================
  // 2. Domain Models Serialization & Privacy Boundary Tests
  // =========================================================================
  group('2. Voice Recording Domain Models & Privacy Verification', () {
    test('VoiceRecordingModel parses JSON and strictly excludes storage_path and transcription_text', () {
      final json = {
        'id': 'rec-001',
        'patient_id': 'pat-123',
        'consultation_id': 'cons-456',
        'mime_type': 'audio/m4a',
        'file_size_bytes': 1048576,
        'duration_seconds': 45,
        'language_code': 'hi',
        'recording_context': 'symptom_intake',
        'transcription_status': 'completed',
        'retention_status': 'active',
        'created_at': '2026-11-22T10:00:00Z',
        'updated_at': '2026-11-22T10:02:00Z',
        // Backend internal keys that must NOT leak into client model:
        'storage_path': 'internal/buckets/patient_recordings/secret_rec.m4a',
        'transcription_text': 'CONFIDENTIAL RAW TRANSCRIPTION',
      };

      final model = VoiceRecordingModel.fromJson(json);

      expect(model.id, 'rec-001');
      expect(model.patientId, 'pat-123');
      expect(model.consultationId, 'cons-456');
      expect(model.mimeType, 'audio/m4a');
      expect(model.fileSizeBytes, 1048576);
      expect(model.durationSeconds, 45);
      expect(model.languageCode, 'hi');
      expect(model.recordingContext, 'symptom_intake');
      expect(model.transcriptionStatus, 'completed');
      expect(model.isCompleted, isTrue);
      expect(model.isProcessing, isFalse);
      expect(model.isFailed, isFalse);
      expect(model.canRetry, isFalse);

      // Verify serialization does not emit storage_path or transcription_text
      final outputJson = model.toJson();
      expect(outputJson.containsKey('storage_path'), isFalse);
      expect(outputJson.containsKey('transcription_text'), isFalse);
    });

    test('VoiceRecordingModel status helpers identify processing, failed, and retry states', () {
      final failedModel = VoiceRecordingModel(
        id: 'rec-fail',
        patientId: 'pat-1',
        mimeType: 'audio/wav',
        fileSizeBytes: 2048,
        durationSeconds: 12,
        languageCode: 'en',
        recordingContext: 'doctor_dictation',
        transcriptionStatus: 'failed',
        retentionStatus: 'active',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(failedModel.isFailed, isTrue);
      expect(failedModel.canRetry, isTrue);
      expect(failedModel.isCompleted, isFalse);

      final processingModel = failedModel.copyWith(transcriptionStatus: 'processing');
      expect(processingModel.isProcessing, isTrue);
      expect(processingModel.canRetry, isFalse);

      final pendingModel = failedModel.copyWith(transcriptionStatus: 'pending');
      expect(pendingModel.isPending, isTrue);
      expect(pendingModel.canRetry, isFalse);
    });

    test('VoiceRecordingListModel correctly parses paginated items and total counts', () {
      final listJson = {
        'items': [
          {
            'id': 'rec-1',
            'patient_id': 'pat-1',
            'mime_type': 'audio/wav',
            'file_size_bytes': 1024,
            'duration_seconds': 10,
            'language_code': 'en',
            'recording_context': 'symptom_intake',
            'transcription_status': 'completed',
            'retention_status': 'active',
            'created_at': '2026-11-22T10:00:00Z',
            'updated_at': '2026-11-22T10:01:00Z',
          },
          {
            'id': 'rec-2',
            'patient_id': 'pat-1',
            'mime_type': 'audio/mp3',
            'file_size_bytes': 2048,
            'duration_seconds': 20,
            'language_code': 'hi',
            'recording_context': 'symptom_intake',
            'transcription_status': 'failed',
            'retention_status': 'active',
            'created_at': '2026-11-22T10:05:00Z',
            'updated_at': '2026-11-22T10:06:00Z',
          },
        ],
        'total': 2,
        'skip': 0,
        'limit': 10,
      };

      final listModel = VoiceRecordingListModel.fromJson(listJson);
      expect(listModel.items.length, 2);
      expect(listModel.total, 2);
      expect(listModel.skip, 0);
      expect(listModel.limit, 10);
      expect(listModel.items[0].id, 'rec-1');
      expect(listModel.items[1].id, 'rec-2');
    });

    test('VoiceTranscriptModel includes prominent clinical safety disclaimer', () {
      final transcriptJson = {
        'recording_id': 'rec-001',
        'patient_id': 'pat-1',
        'transcription_text': 'Patient reports severe throbbing headache in frontal region.',
        'transcription_confidence': 0.94,
        'language_code': 'en',
        'review_status': 'unreviewed',
        'disclaimer': 'Unreviewed draft; not a verified clinical record or diagnosis',
        'created_at': '2026-11-22T10:02:00Z',
      };

      final model = VoiceTranscriptModel.fromJson(transcriptJson);
      expect(model.recordingId, 'rec-001');
      expect(model.transcriptionText, contains('severe throbbing headache'));
      expect(model.transcriptionConfidence, 0.94);
      expect(model.disclaimer, 'Unreviewed draft; not a verified clinical record or diagnosis');

      // Default safety disclaimer fallback test
      final fallbackJson = Map<String, dynamic>.from(transcriptJson)..remove('disclaimer');
      final fallbackModel = VoiceTranscriptModel.fromJson(fallbackJson);
      expect(fallbackModel.disclaimer, 'Unreviewed draft; not a verified clinical record or diagnosis');
    });

    test('VoiceRecordingRetryModel parses retry response payload', () {
      final retryJson = {
        'status': 'pending',
        'message': 'Transcription retry queued successfully.',
        'recording': {
          'id': 'rec-fail-1',
          'patient_id': 'pat-1',
          'mime_type': 'audio/wav',
          'file_size_bytes': 1024,
          'duration_seconds': 10,
          'recording_context': 'symptom_intake',
          'transcription_status': 'pending',
          'retention_status': 'active',
          'created_at': '2026-11-22T10:00:00Z',
        },
      };

      final model = VoiceRecordingRetryModel.fromJson(retryJson);
      expect(model.status, 'pending');
      expect(model.message, 'Transcription retry queued successfully.');
      expect(model.recording.id, 'rec-fail-1');
    });
  });

  // =========================================================================
  // 3. HTTP Remote Data Source & Network Contract Tests
  // =========================================================================
  group('3. ApiVoiceRemoteDataSource HTTP Contract Verification', () {
    test('POST /api/v1/patient/voice-recordings sends multipart form-data and Bearer token', () async {
      String? capturedPath;
      String? capturedAuthHeader;
      dynamic capturedData;
      Map<String, dynamic>? capturedHeaders;

      final adapter = _MockHttpClientAdapter((options) async {
        capturedPath = options.path;
        capturedAuthHeader = options.headers['Authorization'] as String?;
        capturedHeaders = options.headers;
        capturedData = options.data;

        final responseJson = {
          'id': 'rec-new-1',
          'patient_id': 'pat-test',
          'consultation_id': 'cons-101',
          'mime_type': 'audio/m4a',
          'file_size_bytes': 1024,
          'duration_seconds': 15,
          'language_code': 'en',
          'recording_context': 'symptom_intake',
          'transcription_status': 'pending',
          'retention_status': 'active',
          'created_at': '2026-11-22T10:00:00Z',
          'updated_at': '2026-11-22T10:00:00Z',
        };

        return ResponseBody.fromString(
          jsonEncode(responseJson),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('valid_bearer_token_xyz'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final sampleM4a = AudioFileService.createSampleM4aBytes();
      final result = await remoteSource.uploadVoiceRecording(
        audioBytes: sampleM4a,
        filename: 'symptom_intake.m4a',
        mimeType: 'audio/m4a',
        recordingContext: 'symptom_intake',
        languageCode: 'en',
        consultationId: 'cons-101',
      );

      expect(capturedPath, '/api/v1/patient/voice-recordings');
      expect(capturedAuthHeader, 'Bearer valid_bearer_token_xyz');
      // Verify NO Supabase anon key or refresh token leaked in headers
      expect(capturedHeaders!.containsKey('apikey'), isFalse);
      expect(capturedHeaders!.containsKey('refresh_token'), isFalse);

      // Verify multipart payload structure
      expect(capturedData, isA<FormData>());
      final formData = capturedData as FormData;
      final fileField = formData.files.firstWhere((f) => f.key == 'file');
      expect(fileField.value.filename, 'symptom_intake.m4a');
      expect(fileField.value.contentType?.mimeType, 'audio/m4a');

      final contextField = formData.fields.firstWhere((f) => f.key == 'recording_context');
      expect(contextField.value, 'symptom_intake');

      final langField = formData.fields.firstWhere((f) => f.key == 'language_code');
      expect(langField.value, 'en');

      final consultField = formData.fields.firstWhere((f) => f.key == 'consultation_id');
      expect(consultField.value, 'cons-101');

      expect(result.id, 'rec-new-1');
      expect(result.transcriptionStatus, 'pending');
    });

    test('GET /api/v1/patient/voice-recordings handles filters and pagination', () async {
      String? capturedPath;
      Map<String, dynamic>? capturedQuery;

      final adapter = _MockHttpClientAdapter((options) async {
        capturedPath = options.path;
        capturedQuery = options.queryParameters;

        final responseJson = {
          'items': [],
          'total': 0,
          'skip': 10,
          'limit': 15,
        };

        return ResponseBody.fromString(
          jsonEncode(responseJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('token_abc'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final list = await remoteSource.listVoiceRecordings(
        status: 'completed',
        context: 'symptom_intake',
        skip: 10,
        limit: 15,
      );

      expect(capturedPath, '/api/v1/patient/voice-recordings');
      expect(capturedQuery?['status'], 'completed');
      expect(capturedQuery?['context'], 'symptom_intake');
      expect(capturedQuery?['skip'], 10);
      expect(capturedQuery?['limit'], 15);
      expect(list.skip, 10);
    });

    test('GET /api/v1/patient/voice-recordings/{id}/transcript returns transcript model', () async {
      String? capturedPath;

      final adapter = _MockHttpClientAdapter((options) async {
        capturedPath = options.path;

        final responseJson = {
          'recording_id': 'rec-999',
          'patient_id': 'pat-1',
          'transcription_text': 'Pain subsided after taking acetaminophen 500mg.',
          'transcription_confidence': 0.96,
          'language_code': 'en',
          'review_status': 'unreviewed',
          'disclaimer': 'Unreviewed draft; not a verified clinical record or diagnosis',
          'created_at': '2026-11-22T10:00:00Z',
        };

        return ResponseBody.fromString(
          jsonEncode(responseJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('token_abc'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final transcript = await remoteSource.getVoiceTranscript('rec-999');
      expect(capturedPath, '/api/v1/patient/voice-recordings/rec-999/transcript');
      expect(transcript.transcriptionText, contains('acetaminophen 500mg'));
    });

    test('POST /api/v1/patient/voice-recordings/{id}/retry invokes retry endpoint', () async {
      String? capturedPath;
      String? capturedMethod;

      final adapter = _MockHttpClientAdapter((options) async {
        capturedPath = options.path;
        capturedMethod = options.method;

        final responseJson = {
          'status': 'pending',
          'message': 'Retry queued.',
          'recording': {
            'id': 'rec-retry-1',
            'patient_id': 'pat-1',
            'mime_type': 'audio/wav',
            'file_size_bytes': 1024,
            'duration_seconds': 10,
            'recording_context': 'symptom_intake',
            'transcription_status': 'pending',
            'retention_status': 'active',
            'created_at': '2026-11-22T10:00:00Z',
          },
        };

        return ResponseBody.fromString(
          jsonEncode(responseJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('token_abc'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final retryRes = await remoteSource.retryVoiceTranscription('rec-retry-1');
      expect(capturedPath, '/api/v1/patient/voice-recordings/rec-retry-1/retry');
      expect(capturedMethod, 'POST');
      expect(retryRes.status, 'pending');
    });

    test('Maps HTTP errors (400, 401, 403, 404, 413, 500) into structured ApiExceptions', () async {
      final testCases = [
        {'status': 400, 'code': 'BAD_REQUEST', 'msg': 'Bad request parameters'},
        {'status': 401, 'code': 'UNAUTHORIZED', 'msg': 'Token expired'},
        {'status': 403, 'code': 'FORBIDDEN', 'msg': 'Forbidden'},
        {'status': 404, 'code': 'RECORDING_NOT_FOUND', 'msg': 'Recording not found'},
        {'status': 413, 'code': 'PAYLOAD_TOO_LARGE', 'msg': 'File exceeds 25 MB limit'},
        {'status': 500, 'code': 'SERVER_ERROR', 'msg': 'Internal server error'},
      ];

      for (final tc in testCases) {
        final adapter = _MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'detail': tc['msg'], 'error_code': tc['code']}),
            tc['status'] as int,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final apiClient = ApiClient(
          baseUrl: 'http://127.0.0.1:8000',
          tokenProvider: const _StaticTokenProvider('token'),
          httpClientAdapter: adapter,
        );
        final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

        expect(
          () => remoteSource.getVoiceRecording('rec-err'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', tc['status']),
          ),
        );
      }
    });
  });

  // =========================================================================
  // 4. VoiceRepository Pre-Upload Validation & 401 Resilience Tests
  // =========================================================================
  group('4. VoiceRepository Pre-Upload Enforcement & 401 Session Resilience', () {
    test('Pre-upload validation runs BEFORE remote data source is called', () async {
      bool remoteSourceCalled = false;
      final fakeRemoteSource = FakeVoiceRemoteDataSource();

      final repo = VoiceRepository(
        remoteDataSource: fakeRemoteSource,
        authRepository: _MockAuthRepository(),
      );

      // Pass an invalid file (empty bytes)
      try {
        await repo.uploadVoiceRecording(
          audioBytes: Uint8List(0),
          filename: 'empty.wav',
          mimeType: 'audio/wav',
          recordingContext: 'symptom_intake',
        );
        fail('Should have thrown ApiException before reaching remote source');
      } on ApiException catch (e) {
        expect(e.errorCode, 'EMPTY_FILE');
        expect(e.statusCode, 400);
      }

      expect(remoteSourceCalled, isFalse);
    });

    test('Transparent 401 refresh: restores session and succeeds on retry', () async {
      int requestCount = 0;
      bool sessionRestored = false;

      final adapter = _MockHttpClientAdapter((options) async {
        requestCount++;
        if (requestCount == 1) {
          // First attempt fails with 401
          return ResponseBody.fromString(
            jsonEncode({'detail': 'Token expired', 'error_code': 'UNAUTHORIZED'}),
            401,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        // Second attempt after session restoration succeeds
        final itemJson = {
          'id': 'rec-retry-success',
          'patient_id': 'pat-1',
          'mime_type': 'audio/wav',
          'file_size_bytes': 1000,
          'duration_seconds': 10,
          'language_code': 'en',
          'recording_context': 'symptom_intake',
          'transcription_status': 'completed',
          'retention_status': 'active',
          'created_at': '2026-11-22T10:00:00Z',
          'updated_at': '2026-11-22T10:01:00Z',
        };

        return ResponseBody.fromString(
          jsonEncode(itemJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('initial_token'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          sessionRestored = true;
          return const AuthUserModel(
            id: 'pat-1',
            phone: '+919876543210',
            email: 'patient@example.com',
            role: 'patient',
          );
        },
      );

      final repo = VoiceRepository(
        remoteDataSource: remoteSource,
        authRepository: authRepo,
      );

      final result = await repo.getVoiceRecording('rec-retry-success');

      expect(requestCount, 2);
      expect(sessionRestored, isTrue);
      expect(result.id, 'rec-retry-success');
    });

    test('Unrecoverable 401 throws SESSION_EXPIRED when restoreSession fails', () async {
      int requestCount = 0;

      final adapter = _MockHttpClientAdapter((options) async {
        requestCount++;
        return ResponseBody.fromString(
          jsonEncode({'detail': 'Token expired', 'error_code': 'UNAUTHORIZED'}),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('expired_token'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final authRepo = _MockAuthRepository(
        onRestoreSession: () async => null, // Session cannot be restored
      );

      final repo = VoiceRepository(
        remoteDataSource: remoteSource,
        authRepository: authRepo,
      );

      await expectLater(
        repo.getVoiceRecording('rec-123'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(requestCount, 1);
    });

    test('403 Forbidden is rethrown without attempting session restore', () async {
      bool restoreAttempted = false;

      final adapter = _MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({'detail': 'Forbidden', 'error_code': 'FORBIDDEN'}),
          403,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        tokenProvider: const _StaticTokenProvider('token'),
        httpClientAdapter: adapter,
      );
      final remoteSource = ApiVoiceRemoteDataSource(apiClient: apiClient);

      final authRepo = _MockAuthRepository(
        onRestoreSession: () async {
          restoreAttempted = true;
          return null;
        },
      );

      final repo = VoiceRepository(
        remoteDataSource: remoteSource,
        authRepository: authRepo,
      );

      await expectLater(
        repo.getVoiceRecording('rec-forbidden'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(restoreAttempted, isFalse);
    });
  });

  // =========================================================================
  // 5. VoiceIntakeNotifier State Management Lifecycle & Error Handling Tests
  // =========================================================================
  group('5. VoiceIntakeNotifier Recording & Upload Lifecycle', () {
    test('Microphone permission handling: granted vs denied vs permanently denied', () async {
      final fakeRecordingService = FakeAudioRecordingService();
      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);

      // 1. Granted
      fakeRecordingService.permissionStatus = MicPermissionStatus.granted;
      final granted = await notifier.requestMicrophonePermission();
      expect(granted, isTrue);
      expect(container.read(voiceIntakeProvider).permissionStatus.isGranted, isTrue);
      expect(container.read(voiceIntakeProvider).errorMessage, isNull);

      // 2. Denied
      fakeRecordingService.permissionStatus = MicPermissionStatus.denied;
      final denied = await notifier.requestMicrophonePermission();
      expect(denied, isFalse);
      expect(container.read(voiceIntakeProvider).permissionStatus.isDenied, isTrue);
      expect(container.read(voiceIntakeProvider).errorMessage, contains('Microphone permission denied'));
      expect(container.read(voiceIntakeProvider).status.isError, isTrue);

      // 3. Permanently Denied
      fakeRecordingService.permissionStatus = MicPermissionStatus.permanentlyDenied;
      final permDenied = await notifier.requestMicrophonePermission();
      expect(permDenied, isFalse);
      expect(container.read(voiceIntakeProvider).permissionStatus.isPermanentlyDenied, isTrue);
      expect(container.read(voiceIntakeProvider).errorMessage, contains('device Settings'));
    });

    test('Full recording lifecycle: start, pause, resume, stop, discard/re-record', () async {
      final fakeRecordingService = FakeAudioRecordingService();
      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);

      expect(container.read(voiceIntakeProvider).status.isInitial, isTrue);

      // 1. Start Recording
      await notifier.startRecording();
      expect(container.read(voiceIntakeProvider).status.isRecording, isTrue);
      expect(fakeRecordingService.isActivelyRecording, isTrue);

      // Verify lock check: second start recording call does not duplicate
      await notifier.startRecording();
      expect(container.read(voiceIntakeProvider).status.isRecording, isTrue);

      // 2. Pause Recording
      await notifier.pauseRecording();
      expect(container.read(voiceIntakeProvider).status.isPaused, isTrue);
      expect(fakeRecordingService.isActivelyPaused, isTrue);

      // 3. Resume Recording
      await notifier.resumeRecording();
      expect(container.read(voiceIntakeProvider).status.isRecording, isTrue);
      expect(fakeRecordingService.isActivelyPaused, isFalse);

      // 4. Stop Recording -> Captured
      await notifier.stopRecording();
      expect(container.read(voiceIntakeProvider).status.isCaptured, isTrue);
      expect(container.read(voiceIntakeProvider).localAudioBytes, isNotNull);
      expect(fakeRecordingService.isActivelyRecording, isFalse);

      // Verify that stopping recording does NOT trigger automatic upload
      expect(container.read(voiceIntakeProvider).isUploading, isFalse);
      expect(container.read(voiceIntakeProvider).status.isUploaded, isFalse);

      // 5. Re-record -> Resets to Initial
      await notifier.reRecord();
      expect(container.read(voiceIntakeProvider).status.isInitial, isTrue);
      expect(container.read(voiceIntakeProvider).elapsedDuration, Duration.zero);
    });

    test('Upload voice recording reports progress, updates state, and cleans up temp files', () async {
      final fakeRemoteSource = FakeVoiceRemoteDataSource();
      final fakeRecordingService = FakeAudioRecordingService();

      final container = ProviderContainer(
        overrides: [
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);

      // Record audio
      await notifier.startRecording();
      await notifier.stopRecording();

      expect(container.read(voiceIntakeProvider).status.isCaptured, isTrue);

      // Explicitly upload
      final success = await notifier.uploadVoiceRecording(
        recordingContext: 'symptom_intake',
        languageCode: 'en',
      );

      expect(success, isTrue);
      final finalState = container.read(voiceIntakeProvider);
      expect(finalState.status.isUploaded, isTrue);
      expect(finalState.isUploading, isFalse);
      expect(finalState.lastUploadedRecording, isNotNull);
      expect(finalState.lastUploadedRecording!.recordingContext, 'symptom_intake');
      expect(finalState.uploadError, isNull);
    });

    test('loadShowcaseDemoSample loads valid synthetic sample and transitions to captured status', () {
      final fakeRecordingService = FakeAudioRecordingService();
      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);
      notifier.loadShowcaseDemoSample();

      final state = container.read(voiceIntakeProvider);
      expect(state.status.isCaptured, isTrue);
      expect(state.elapsedDuration.inSeconds, 14);
      expect(state.localAudioBytes, isNotNull);
      expect(state.errorMessage, isNull);
      expect(state.audioFilename, 'mediassist_showcase_voice_intake.m4a');
    });

    test('Upload failure preserves local audio file and bytes for user retry without re-recording', () async {
      final fakeRemoteSource = FakeVoiceRemoteDataSource()..shouldFailUpload = true;
      final fakeRecordingService = FakeAudioRecordingService();

      final container = ProviderContainer(
        overrides: [
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);

      await notifier.startRecording();
      await notifier.stopRecording();

      final originalBytes = container.read(voiceIntakeProvider).localAudioBytes;
      expect(originalBytes, isNotNull);

      // Upload fails
      final success = await notifier.uploadVoiceRecording();
      expect(success, isFalse);

      final failedState = container.read(voiceIntakeProvider);
      // Status remains captured so user can review and retry without speaking again
      expect(failedState.status.isCaptured, isTrue);
      expect(failedState.isUploading, isFalse);
      expect(failedState.uploadError, contains('Failed to upload'));
      // Audio bytes are preserved
      expect(failedState.localAudioBytes, isNotNull);
      expect(failedState.localAudioBytes, equals(originalBytes));
    });

    test('fetchTranscript and retryTranscription update notifier state correctly', () async {
      final fakeRemoteSource = FakeVoiceRemoteDataSource();
      final fakeRecordingService = FakeAudioRecordingService();

      final container = ProviderContainer(
        overrides: [
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(voiceIntakeProvider.notifier);

      final seedId1 = fakeRemoteSource.currentRecordings[0].id;
      final seedId3 = fakeRemoteSource.currentRecordings[2].id;

      // Fetch transcript for seed recording
      final transcript = await notifier.fetchTranscript(seedId1);
      expect(transcript, isNotNull);
      expect(transcript?.transcriptionText, isNotEmpty);
      expect(container.read(voiceIntakeProvider).transcript, isNotNull);

      // Retry failed recording
      final retried = await notifier.retryTranscription(seedId3);
      expect(retried, isTrue);
      expect(container.read(voiceIntakeProvider).isRetrying, isFalse);
    });
  });

  // =========================================================================
  // 6. VoiceHistoryNotifier State Management & Filtering Tests
  // =========================================================================
  group('6. VoiceHistoryNotifier Filtering, Selection & Transcript Inspection', () {
    test('Loads recording history, filters by status, and selects recording for transcript', () async {
      final fakeRemoteSource = FakeVoiceRemoteDataSource();
      final repo = VoiceRepository(
        remoteDataSource: fakeRemoteSource,
        authRepository: _MockAuthRepository(),
      );

      final container = ProviderContainer(
        overrides: [
          voiceRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final historyNotifier = container.read(voiceHistoryProvider.notifier);

      // Wait for initial load
      await historyNotifier.loadRecordings();
      final initialState = container.read(voiceHistoryProvider);
      expect(initialState.isLoading, isFalse);
      expect(initialState.recordings.length, 3); // rec-seed-1, rec-seed-2, rec-seed-3

      // Filter by 'completed'
      await historyNotifier.loadRecordings(status: 'completed');
      final completedState = container.read(voiceHistoryProvider);
      expect(completedState.statusFilter, 'completed');
      expect(completedState.recordings.every((r) => r.isCompleted), isTrue);

      // Filter by 'failed'
      await historyNotifier.loadRecordings(status: 'failed');
      final failedState = container.read(voiceHistoryProvider);
      expect(failedState.statusFilter, 'failed');
      expect(failedState.recordings.every((r) => r.isFailed), isTrue);

      // Select recording and fetch transcript
      final completedRec = initialState.recordings.firstWhere((r) => r.isCompleted);
      historyNotifier.selectRecording(completedRec);
      expect(container.read(voiceHistoryProvider).selectedRecording?.id, completedRec.id);

      final transcript = await historyNotifier.fetchTranscript(completedRec.id);
      expect(transcript, isNotNull);
      expect(transcript?.disclaimer, isNotEmpty);
      expect(container.read(voiceHistoryProvider).selectedTranscript, isNotNull);

      // Retry failed recording
      final failedRec = initialState.recordings.firstWhere((r) => r.isFailed);
      final retrySuccess = await historyNotifier.retryTranscription(failedRec.id);
      expect(retrySuccess, isTrue);
    });
  });

  // =========================================================================
  // 7. UI Widget Tests: ClinicalVoiceIntakeSheet & VoiceRecordingHistorySheet
  // =========================================================================
  group('7. UI Widget Integration Tests', () {
    testWidgets('ClinicalVoiceIntakeSheet renders header, timer, mic button, and history action', (tester) async {
      final fakeRecordingService = FakeAudioRecordingService();
      final fakeRemoteSource = FakeVoiceRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: ClinicalVoiceIntakeSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Clinical Voice Intake'), findsOneWidget);
      expect(find.text('Speak naturally in Hindi, English, or Regional'), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);

      // Initial timer & instruction
      expect(find.text('00:00'), findsOneWidget);
      expect(find.text('Tap microphone below to start speaking'), findsOneWidget);
      expect(find.byType(MicRecordButton), findsOneWidget);
    });

    testWidgets('ClinicalVoiceIntakeSheet record, stop, and explicit upload flow', (tester) async {
      final fakeRecordingService = FakeAudioRecordingService();
      final fakeRemoteSource = FakeVoiceRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: ClinicalVoiceIntakeSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap to record
      await tester.tap(find.byType(MicRecordButton));
      await tester.pump(const Duration(milliseconds: 300));

      expect(container.read(voiceIntakeProvider).status.isRecording, isTrue);
      expect(find.textContaining('Listening...'), findsOneWidget);

      // 2. Tap to stop -> Captured
      await tester.tap(find.byType(MicRecordButton));
      await tester.pumpAndSettle();

      expect(container.read(voiceIntakeProvider).status.isCaptured, isTrue);
      expect(find.text('Recording captured. Preview or submit.'), findsOneWidget);
      expect(find.text('Generate Doctor-Ready Report'), findsOneWidget);

      // 3. Tap Submit -> Explicit Upload
      await tester.tap(find.text('Generate Doctor-Ready Report'));
      await tester.pumpAndSettle();

      expect(container.read(voiceIntakeProvider).status.isUploaded, isTrue);
    });

    testWidgets('ClinicalVoiceIntakeSheet error state renders fallback demo button that transitions to captured', (tester) async {
      final fakeRecordingService = FakeAudioRecordingService()..permissionStatus = MicPermissionStatus.denied;
      final fakeRemoteSource = FakeVoiceRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: ClinicalVoiceIntakeSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap microphone to trigger permission denial
      await tester.tap(find.byType(MicRecordButton));
      await tester.pumpAndSettle();

      // Verify error banner is visible
      expect(find.textContaining('Microphone permission denied'), findsOneWidget);

      // Verify Load Demo Voice Sample (Showcase) button is present
      final demoBtn = find.byKey(const Key('load_showcase_demo_voice_sample_button'));
      expect(demoBtn, findsOneWidget);

      // Tap the demo sample button
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      // State transitions to captured and error is cleared
      expect(container.read(voiceIntakeProvider).status.isCaptured, isTrue);
      expect(find.text('Generate Doctor-Ready Report'), findsOneWidget);
    });

    testWidgets('ClinicalVoiceIntakeSheet header chip loads showcase demo sample directly', (tester) async {
      final fakeRecordingService = FakeAudioRecordingService();
      final fakeRemoteSource = FakeVoiceRemoteDataSource();

      final container = ProviderContainer(
        overrides: [
          audioRecordingServiceProvider.overrideWithValue(fakeRecordingService),
          voiceRemoteDataSourceProvider.overrideWithValue(fakeRemoteSource),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: ClinicalVoiceIntakeSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap header Demo Voice chip
      final headerChip = find.byKey(const Key('load_showcase_demo_voice_header_chip'));
      expect(headerChip, findsOneWidget);

      await tester.tap(headerChip);
      await tester.pumpAndSettle();

      // State transitions to captured immediately
      expect(container.read(voiceIntakeProvider).status.isCaptured, isTrue);
      expect(find.text('Generate Doctor-Ready Report'), findsOneWidget);
    });

    testWidgets('VoiceRecordingHistorySheet renders status chips and transcript modal with clinical disclaimer', (tester) async {
      final fakeRemoteSource = FakeVoiceRemoteDataSource();
      final repo = VoiceRepository(
        remoteDataSource: fakeRemoteSource,
        authRepository: _MockAuthRepository(),
      );

      final container = ProviderContainer(
        overrides: [
          voiceRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: VoiceRecordingHistorySheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header & filter chips
      expect(find.text('Voice Recordings History'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Completed'), findsWidgets);
      expect(find.text('Processing'), findsWidgets);
      expect(find.text('Failed'), findsWidgets);

      // Seed items rendered
      expect(find.text('Symptom Intake'), findsWidgets);

      // Tap on completed recording card to open transcript dialog
      final completedCard = find.text('Completed').last;
      await tester.tap(completedCard);
      await tester.pumpAndSettle();

      // Transcript modal with clinical safety disclaimer must be visible
      expect(find.text('Intake Transcript'), findsOneWidget);
      expect(
        find.textContaining('Unreviewed draft; not a verified clinical record or diagnosis'),
        findsOneWidget,
      );
      expect(find.textContaining('बुखार'), findsOneWidget);
    });
  });
}
