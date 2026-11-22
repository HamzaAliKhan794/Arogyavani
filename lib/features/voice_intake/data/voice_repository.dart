import 'dart:typed_data';

import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import '../models/voice_recording_model.dart';
import '../services/audio_file_service.dart';
import 'voice_remote_data_source.dart';

/// Repository coordinating patient voice recording data operations,
/// providing transparent 401 session refresh retries and pre-upload validation.
class VoiceRepository {
  final VoiceRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  VoiceRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        // Attempt silent session restoration / refresh
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          // Retry the operation once with the refreshed credentials
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Uploads a voice recording binary with pre-upload format and size validation.
  Future<VoiceRecordingModel> uploadVoiceRecording({
    required Uint8List audioBytes,
    required String filename,
    required String mimeType,
    String recordingContext = VoiceRecordingContexts.symptomIntake,
    String? languageCode,
    String? consultationId,
    void Function(int sent, int total)? onProgress,
  }) {
    // 1. Client-side validation: format, MIME, size (25MB limit), magic bytes
    AudioFileService.validatePreUpload(
      bytes: audioBytes,
      filename: filename,
      mimeType: mimeType,
    );

    // 2. Network upload with transparent 401 retry
    return _executeWithRefresh(
      () => remoteDataSource.uploadVoiceRecording(
        audioBytes: audioBytes,
        filename: filename,
        mimeType: mimeType,
        recordingContext: recordingContext,
        languageCode: languageCode,
        consultationId: consultationId,
        onProgress: onProgress,
      ),
    );
  }

  /// Retrieves a paginated list of voice recordings owned by the patient.
  Future<VoiceRecordingListModel> listVoiceRecordings({
    String? status,
    String? context,
    int skip = 0,
    int limit = 50,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.listVoiceRecordings(
        status: status,
        context: context,
        skip: skip,
        limit: limit,
      ),
    );
  }

  /// Retrieves metadata for a specific voice recording.
  Future<VoiceRecordingModel> getVoiceRecording(String recordingId) {
    return _executeWithRefresh(() => remoteDataSource.getVoiceRecording(recordingId));
  }

  /// Retrieves the transcript text for a completed voice recording.
  Future<VoiceTranscriptModel> getVoiceTranscript(String recordingId) {
    return _executeWithRefresh(() => remoteDataSource.getVoiceTranscript(recordingId));
  }

  /// Requests a transcription retry for an eligible failed voice recording.
  Future<VoiceRecordingRetryModel> retryVoiceTranscription(String recordingId) {
    return _executeWithRefresh(() => remoteDataSource.retryVoiceTranscription(recordingId));
  }
}
