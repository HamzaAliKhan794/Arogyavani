import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';

import '../models/clinical_summary_model.dart';
import 'clinical_summary_remote_data_source.dart';

/// Real HTTP implementation of [ClinicalSummaryRemoteDataSource] talking to FastAPI backend.
class ApiClinicalSummaryRemoteDataSource implements ClinicalSummaryRemoteDataSource {
  final ApiClient apiClient;

  const ApiClinicalSummaryRemoteDataSource({required this.apiClient});

  @override
  Future<ClinicalSummaryResponse> generateClinicalSummary({
    String? consultationId,
    String? voiceRecordingId,
  }) async {
    final payload = ClinicalSummaryGenerateRequest(
      consultationId: consultationId,
      voiceRecordingId: voiceRecordingId,
    ).toJson();

    final response = await apiClient.post(
      '/api/v1/patient/clinical-summary/generate',
      data: payload.isNotEmpty ? payload : null,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalSummaryResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from summary generation endpoint.',
    );
  }

  @override
  Future<ClinicalSummaryListResponse> listClinicalSummaries({
    int skip = 0,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      '/api/v1/patient/clinical-summary',
      queryParameters: {
        'skip': skip,
        'limit': limit,
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalSummaryListResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from list summaries endpoint.',
    );
  }

  @override
  Future<ClinicalSummaryResponse> getClinicalSummary(String summaryId) async {
    final response = await apiClient.get(
      '/api/v1/patient/clinical-summary/$summaryId',
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalSummaryResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from get summary endpoint.',
    );
  }

  @override
  Future<ClinicalSummaryResponse> updateClinicalSummary(
    String summaryId,
    ClinicalSummaryUpdate update,
  ) async {
    final response = await apiClient.patch(
      '/api/v1/patient/clinical-summary/$summaryId',
      data: update.toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalSummaryResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from update summary endpoint.',
    );
  }

  @override
  Future<ClinicalSummaryConfirmResponse> confirmClinicalSummary(String summaryId) async {
    final response = await apiClient.post(
      '/api/v1/patient/clinical-summary/$summaryId/confirm',
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalSummaryConfirmResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from confirm summary endpoint.',
    );
  }
}
