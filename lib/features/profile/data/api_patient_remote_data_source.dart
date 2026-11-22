import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/medical_history_model.dart';
import '../models/patient_profile_model.dart';
import 'patient_remote_data_source.dart';

/// Real API implementation of [PatientRemoteDataSource] connecting to FastAPI endpoints.
class ApiPatientRemoteDataSource implements PatientRemoteDataSource {
  final ApiClient apiClient;

  ApiPatientRemoteDataSource({required this.apiClient});

  @override
  Future<PatientProfileModel> getProfile() async {
    final response = await apiClient.get('/api/v1/patient/profile');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PatientProfileModel.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected profile response format received from backend server.',
    );
  }

  @override
  Future<PatientProfileModel> updateProfile(Map<String, dynamic> updates) async {
    final response = await apiClient.patch('/api/v1/patient/profile', data: updates);
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return PatientProfileModel.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected profile update response format received from backend server.',
    );
  }

  @override
  Future<MedicalHistoryModel?> getMedicalHistory({String? historyId}) async {
    try {
      final response = await apiClient.get(
        '/api/v1/patient/medical-history',
        queryParameters: historyId != null ? {'history_id': historyId} : null,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MedicalHistoryModel.fromJson(data);
      }
      return null;
    } on ApiException catch (e) {
      if (e.isNotFound) {
        return null; // Empty history is represented as null rather than throwing
      }
      rethrow;
    }
  }

  @override
  Future<MedicalHistoryModel> createOrReplaceMedicalHistory(
    MedicalHistoryCreateUpdate data, {
    String? historyId,
  }) async {
    final response = await apiClient.put(
      '/api/v1/patient/medical-history',
      data: data.toJson(),
      queryParameters: historyId != null ? {'history_id': historyId} : null,
    );
    final resData = response.data;
    if (resData is Map<String, dynamic>) {
      return MedicalHistoryModel.fromJson(resData);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected medical history response format received from backend server.',
    );
  }

  @override
  Future<MedicalHistoryModel> patchMedicalHistory(
    MedicalHistoryPatch data, {
    String? historyId,
  }) async {
    final response = await apiClient.patch(
      '/api/v1/patient/medical-history',
      data: data.toJson(),
      queryParameters: historyId != null ? {'history_id': historyId} : null,
    );
    final resData = response.data;
    if (resData is Map<String, dynamic>) {
      return MedicalHistoryModel.fromJson(resData);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected medical history patch response format received from backend server.',
    );
  }
}
