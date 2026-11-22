import 'dart:typed_data';
import 'package:dio/dio.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import '../models/voice_recording_model.dart';
import 'voice_remote_data_source.dart';

/// Real implementation of [VoiceRemoteDataSource] communicating with FastAPI backend.
class ApiVoiceRemoteDataSource implements VoiceRemoteDataSource {
  final ApiClient apiClient;

  const ApiVoiceRemoteDataSource({required this.apiClient});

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
    final formMap = <String, dynamic>{
      'file': MultipartFile.fromBytes(
        audioBytes,
        filename: filename,
        contentType: DioMediaType.parse(mimeType),
      ),
      'recording_context': recordingContext,
      if (languageCode != null && languageCode.trim().isNotEmpty)
        'language_code': languageCode.trim(),
      if (consultationId != null && consultationId.trim().isNotEmpty)
        'consultation_id': consultationId.trim(),
    };

    final formData = FormData.fromMap(formMap);

    final response = await apiClient.post(
      '/api/v1/patient/voice-recordings',
      data: formData,
      onSendProgress: onProgress,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VoiceRecordingModel.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from voice recording upload endpoint.',
    );
  }

  @override
  Future<VoiceRecordingListModel> listVoiceRecordings({
    String? status,
    String? context,
    int skip = 0,
    int limit = 50,
  }) async {
    final queryParams = <String, dynamic>{
      'skip': skip,
      'limit': limit,
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (context != null && context.trim().isNotEmpty) 'context': context.trim(),
    };

    final response = await apiClient.get(
      '/api/v1/patient/voice-recordings',
      queryParameters: queryParams,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VoiceRecordingListModel.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from voice recordings list endpoint.',
    );
  }

  @override
  Future<VoiceRecordingModel> getVoiceRecording(String recordingId) async {
    final response = await apiClient.get('/api/v1/patient/voice-recordings/$recordingId');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VoiceRecordingModel.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from voice recording metadata endpoint.',
    );
  }

  @override
  Future<VoiceTranscriptModel> getVoiceTranscript(String recordingId) async {
    final response = await apiClient.get('/api/v1/patient/voice-recordings/$recordingId/transcript');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VoiceTranscriptModel.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from voice transcript endpoint.',
    );
  }

  @override
  Future<VoiceRecordingRetryModel> retryVoiceTranscription(String recordingId) async {
    final response = await apiClient.post('/api/v1/patient/voice-recordings/$recordingId/retry');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return VoiceRecordingRetryModel.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from voice retry endpoint.',
    );
  }
}
