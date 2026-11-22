import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';

import '../models/clinical_extraction_model.dart';
import 'clinical_extraction_remote_data_source.dart';

/// Real HTTP implementation of [ClinicalExtractionRemoteDataSource] talking to FastAPI backend.
class ApiClinicalExtractionRemoteDataSource implements ClinicalExtractionRemoteDataSource {
  final ApiClient apiClient;

  const ApiClinicalExtractionRemoteDataSource({required this.apiClient});

  @override
  Future<ClinicalExtractionResponse> extractClinicalHistory(
    String recordingId, {
    bool forceReextract = false,
  }) async {
    final response = await apiClient.post(
      '/api/v1/patient/voice-recordings/$recordingId/extract-history',
      data: ClinicalExtractionRequest(forceReextract: forceReextract).toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalExtractionResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from extract-history endpoint.',
    );
  }

  @override
  Future<ClinicalExtractionListResponse> listClinicalExtractions({
    int skip = 0,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      '/api/v1/patient/clinical-extractions',
      queryParameters: {
        'skip': skip,
        'limit': limit,
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalExtractionListResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from list extractions endpoint.',
    );
  }

  @override
  Future<ClinicalExtractionResponse> getClinicalExtraction(String extractionId) async {
    final response = await apiClient.get(
      '/api/v1/patient/clinical-extractions/$extractionId',
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalExtractionResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from get extraction endpoint.',
    );
  }

  @override
  Future<ClinicalExtractionResponse> updateClinicalExtraction(
    String extractionId, {
    ExtractedClinicalData? extractedData,
    String? patientNotes,
  }) async {
    final payload = ClinicalExtractionUpdate(
      extractedData: extractedData,
      patientNotes: patientNotes,
    ).toJson();

    final response = await apiClient.patch(
      '/api/v1/patient/clinical-extractions/$extractionId',
      data: payload,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalExtractionResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from update extraction endpoint.',
    );
  }

  @override
  Future<ClinicalExtractionConfirmResponse> confirmClinicalExtraction(String extractionId) async {
    final response = await apiClient.post(
      '/api/v1/patient/clinical-extractions/$extractionId/confirm',
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ClinicalExtractionConfirmResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from confirm extraction endpoint.',
    );
  }
}
