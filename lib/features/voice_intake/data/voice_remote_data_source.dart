import 'dart:typed_data';

import '../models/voice_recording_model.dart';

/// Contract for patient voice recording operations against the FastAPI backend.
abstract class VoiceRemoteDataSource {
  /// Uploads audio binary with metadata and schedules background transcription.
  Future<VoiceRecordingModel> uploadVoiceRecording({
    required Uint8List audioBytes,
    required String filename,
    required String mimeType,
    String recordingContext = VoiceRecordingContexts.symptomIntake,
    String? languageCode,
    String? consultationId,
    void Function(int sent, int total)? onProgress,
  });

  /// Retrieves a paginated list of voice recordings owned by the patient.
  Future<VoiceRecordingListModel> listVoiceRecordings({
    String? status,
    String? context,
    int skip = 0,
    int limit = 50,
  });

  /// Retrieves metadata and processing status for a single voice recording.
  Future<VoiceRecordingModel> getVoiceRecording(String recordingId);

  /// Retrieves the completed transcript text for a voice recording.
  Future<VoiceTranscriptModel> getVoiceTranscript(String recordingId);

  /// Requests a transcription retry for an eligible failed voice recording.
  Future<VoiceRecordingRetryModel> retryVoiceTranscription(String recordingId);
}
