import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/patient_share_model.dart';
import 'patient_share_remote_data_source.dart';

/// Real HTTP implementation of [PatientShareRemoteDataSource] communicating with FastAPI backend.
class ApiPatientShareRemoteDataSource implements PatientShareRemoteDataSource {
  final ApiClient apiClient;

  const ApiPatientShareRemoteDataSource({required this.apiClient});

  @override
  Future<PatientShareCreateResponse> createShare(PatientShareCreateRequest request) async {
    final response = await apiClient.post(
      '/api/v1/patient/shares',
      data: request.toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PatientShareCreateResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from share creation endpoint.',
    );
  }

  @override
  Future<List<PatientShareSummaryResponse>> listShares() async {
    final response = await apiClient.get('/api/v1/patient/shares');

    final data = response.data;
    if (data is List) {
      return data
          .map((item) => PatientShareSummaryResponse.fromJson(item as Map<String, dynamic>))
          .toList();
    } else if (data is Map<String, dynamic> && data['items'] is List) {
      return (data['items'] as List)
          .map((item) => PatientShareSummaryResponse.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from list shares endpoint.',
    );
  }

  @override
  Future<PatientShareDetailResponse> getShareDetail(String shareId) async {
    final response = await apiClient.get('/api/v1/patient/shares/$shareId');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PatientShareDetailResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from share detail endpoint.',
    );
  }

  @override
  Future<PatientShareRevokeResponse> revokeShare(String shareId) async {
    final response = await apiClient.post('/api/v1/patient/shares/$shareId/revoke');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PatientShareRevokeResponse.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from share revocation endpoint.',
    );
  }
}
