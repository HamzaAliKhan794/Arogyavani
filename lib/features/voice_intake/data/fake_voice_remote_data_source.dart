import 'dart:typed_data';

import 'package:arogyavani/core/network/api_exception.dart';
import '../models/voice_recording_model.dart';
import 'voice_remote_data_source.dart';

/// Testable in-memory fake implementation of [VoiceRemoteDataSource].
class FakeVoiceRemoteDataSource implements VoiceRemoteDataSource {
  bool shouldFailUpload;
  bool shouldFailList;
  bool shouldFailGet;
  bool shouldFailTranscript;
  bool shouldFailRetry;
  bool shouldThrow401;
  bool shouldThrow403;
  bool transcriptNotReady;
  bool transcriptFailed;

  final List<VoiceRecordingModel> _recordings = [];
  final Map<String, VoiceTranscriptModel> _transcripts = {};

  FakeVoiceRemoteDataSource({
    this.shouldFailUpload = false,
    this.shouldFailList = false,
    this.shouldFailGet = false,
    this.shouldFailTranscript = false,
    this.shouldFailRetry = false,
    this.shouldThrow401 = false,
    this.shouldThrow403 = false,
    this.transcriptNotReady = false,
    this.transcriptFailed = false,
    List<VoiceRecordingModel>? initialRecordings,
  }) {
    if (initialRecordings != null) {
      _recordings.addAll(initialRecordings);
    } else {
      _recordings.addAll(_createDefaultRecordings());
    }

    _populateDefaultTranscripts();
  }

  List<VoiceRecordingModel> get currentRecordings => List.unmodifiable(_recordings);

  static List<VoiceRecordingModel> _createDefaultRecordings() {
    return [
      VoiceRecordingModel(
        id: 'rec-00000000-0000-0000-0000-000000000001',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        mimeType: 'audio/m4a',
        fileSizeBytes: 1048576,
        durationSeconds: 45,
        languageCode: 'hi',
        recordingContext: VoiceRecordingContexts.symptomIntake,
        transcriptionStatus: TranscriptionStatuses.completed,
        retentionStatus: 'active',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      VoiceRecordingModel(
        id: 'rec-00000000-0000-0000-0000-000000000002',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        mimeType: 'audio/wav',
        fileSizeBytes: 2097152,
        durationSeconds: 62,
        languageCode: 'en',
        recordingContext: VoiceRecordingContexts.symptomIntake,
        transcriptionStatus: TranscriptionStatuses.processing,
        retentionStatus: 'active',
        createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
        updatedAt: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
      VoiceRecordingModel(
        id: 'rec-00000000-0000-0000-0000-000000000003',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        mimeType: 'audio/mp3',
        fileSizeBytes: 524288,
        durationSeconds: 28,
        languageCode: 'kn',
        recordingContext: VoiceRecordingContexts.symptomIntake,
        transcriptionStatus: TranscriptionStatuses.failed,
        retentionStatus: 'active',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
        errorMessage: 'Background speech recognition worker timed out.',
      ),
    ];
  }

  void _populateDefaultTranscripts() {
    _transcripts['rec-00000000-0000-0000-0000-000000000001'] = VoiceTranscriptModel(
      recordingId: 'rec-00000000-0000-0000-0000-000000000001',
      patientId: 'pat-00000000-0000-0000-0000-000000000001',
      transcriptionStatus: 'completed',
      transcriptionText:
          'पिछले तीन दिनों से तेज बुखार और सिरदर्द है। सांस लेने में हल्की तकलीफ भी महसूस हो रही है।',
      transcriptionConfidence: 0.94,
      transcriptionService: 'whisper-large-v3',
      languageCode: 'hi',
      reviewStatus: 'unreviewed',
      disclaimer: 'Unreviewed draft; not a verified clinical record or diagnosis',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
    );
  }

  void _checkAuth() {
    if (shouldThrow401) {
      throw const ApiException(
        statusCode: 401,
        errorCode: 'TOKEN_EXPIRED',
        message: 'Authentication token has expired. Signature has expired.',
      );
    }
    if (shouldThrow403) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'FORBIDDEN',
        message: 'Forbidden: Insufficient permissions to access this recording.',
      );
    }
  }

  @override
  Future<VoiceRecordingModel> uploadVoiceRecording({
    required Uint8List audioBytes,
    required String filename,
    required String mimeType,
    String recordingContext = VoiceRecordingContexts.symptomIntake,
    String? languageCode,
    String? consultationId,
    void Function(int sent, int total)? onProgress,
  }) async {
    _checkAuth();

    if (shouldFailUpload) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'UPLOAD_FAILED',
        message: 'Failed to upload voice recording to private object storage.',
      );
    }

    if (audioBytes.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'EMPTY_FILE',
        message: 'Uploaded audio file is empty (0 bytes).',
      );
    }

    if (onProgress != null) {
      onProgress(audioBytes.length ~/ 2, audioBytes.length);
      onProgress(audioBytes.length, audioBytes.length);
    }

    final newRecording = VoiceRecordingModel(
      id: 'rec-${DateTime.now().millisecondsSinceEpoch}',
      patientId: 'pat-current-user',
      consultationId: consultationId,
      mimeType: mimeType,
      fileSizeBytes: audioBytes.length,
      durationSeconds: 15,
      languageCode: languageCode,
      recordingContext: recordingContext,
      transcriptionStatus: TranscriptionStatuses.pending,
      retentionStatus: 'active',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _recordings.insert(0, newRecording);
    return newRecording;
  }

  @override
  Future<VoiceRecordingListModel> listVoiceRecordings({
    String? status,
    String? context,
    int skip = 0,
    int limit = 50,
  }) async {
    _checkAuth();

    if (shouldFailList) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'FETCH_FAILED',
        message: 'Failed to fetch voice recordings from MediAssist server.',
      );
    }

    var filtered = _recordings;
    if (status != null && status.isNotEmpty) {
      filtered = filtered.where((r) => r.transcriptionStatus == status).toList();
    }
    if (context != null && context.isNotEmpty) {
      filtered = filtered.where((r) => r.recordingContext == context).toList();
    }

    final paginated = filtered.skip(skip).take(limit).toList();
    return VoiceRecordingListModel(
      items: paginated,
      total: filtered.length,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<VoiceRecordingModel> getVoiceRecording(String recordingId) async {
    _checkAuth();

    if (shouldFailGet) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'GET_FAILED',
        message: 'Failed to retrieve voice recording metadata.',
      );
    }

    final match = _recordings.where((r) => r.id == recordingId).firstOrNull;
    if (match == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'RECORDING_NOT_FOUND',
        message: 'Voice recording not found or does not belong to the authenticated patient.',
      );
    }

    return match;
  }

  @override
  Future<VoiceTranscriptModel> getVoiceTranscript(String recordingId) async {
    _checkAuth();

    if (shouldFailTranscript) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'TRANSCRIPT_FAILED',
        message: 'Failed to retrieve transcript text from server.',
      );
    }

    if (transcriptNotReady) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'TRANSCRIPTION_NOT_READY',
        message: 'Voice recording transcription is still in progress. Please check back shortly.',
      );
    }

    if (transcriptFailed) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'TRANSCRIPTION_FAILED',
        message: 'Voice recording transcription has failed. You may retry transcription.',
      );
    }

    final transcript = _transcripts[recordingId];
    if (transcript == null) {
      throw const ApiException(
        statusCode: 409,
        errorCode: 'TRANSCRIPTION_NOT_AVAILABLE',
        message: 'No transcript is currently available for this voice recording.',
      );
    }

    return transcript;
  }

  @override
  Future<VoiceRecordingRetryModel> retryVoiceTranscription(String recordingId) async {
    _checkAuth();

    if (shouldFailRetry) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'RETRY_FAILED',
        message: 'Unable to schedule transcription retry job.',
      );
    }

    final index = _recordings.indexWhere((r) => r.id == recordingId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'RECORDING_NOT_FOUND',
        message: 'Voice recording not found or does not belong to the authenticated patient.',
      );
    }

    final rec = _recordings[index];
    if (rec.transcriptionStatus == TranscriptionStatuses.completed) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'RECORDING_ALREADY_COMPLETED',
        message: 'This voice recording has already been successfully transcribed.',
      );
    }
    if (rec.transcriptionStatus == TranscriptionStatuses.processing) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'TRANSCRIPTION_IN_PROGRESS',
        message: 'This voice recording is currently being processed.',
      );
    }

    final updated = VoiceRecordingModel(
      id: rec.id,
      patientId: rec.patientId,
      consultationId: rec.consultationId,
      mimeType: rec.mimeType,
      fileSizeBytes: rec.fileSizeBytes,
      durationSeconds: rec.durationSeconds,
      languageCode: rec.languageCode,
      recordingContext: rec.recordingContext,
      transcriptionStatus: TranscriptionStatuses.pending,
      retentionStatus: rec.retentionStatus,
      retainUntil: rec.retainUntil,
      createdAt: rec.createdAt,
      updatedAt: DateTime.now(),
      errorMessage: null,
    );

    _recordings[index] = updated;

    return VoiceRecordingRetryModel(
      status: 'accepted',
      message: 'Transcription retry scheduled successfully',
      recording: updated,
    );
  }
}
