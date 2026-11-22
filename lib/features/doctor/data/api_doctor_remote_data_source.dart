import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/doctor_models.dart';
import 'doctor_remote_data_source.dart';

/// Real HTTP implementation of [DoctorRemoteDataSource] talking to FastAPI backend.
class ApiDoctorRemoteDataSource implements DoctorRemoteDataSource {
  final ApiClient apiClient;

  const ApiDoctorRemoteDataSource({required this.apiClient});

  @override
  Future<DoctorProfileResponse> getProfile() async {
    final response = await apiClient.get('/api/v1/doctor/profile');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DoctorProfileResponse.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from doctor profile endpoint.',
    );
  }

  @override
  Future<DoctorProfileResponse> updateProfile(DoctorProfileUpdate update) async {
    final response = await apiClient.patch(
      '/api/v1/doctor/profile',
      data: update.toJson(),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DoctorProfileResponse.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from update doctor profile endpoint.',
    );
  }

  @override
  Future<DoctorVerificationStatusResponse> getVerificationStatus() async {
    final response = await apiClient.get('/api/v1/doctor/verification-status');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DoctorVerificationStatusResponse.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from doctor verification status endpoint.',
    );
  }

  @override
  Future<DoctorShareRedeemResponse> redeemShare(DoctorShareRedeemRequest request) async {
    final response = await apiClient.post(
      '/api/v1/doctor/shares/redeem',
      data: request.toJson(),
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DoctorShareRedeemResponse.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from share redemption endpoint.',
    );
  }

  @override
  Future<List<DoctorSharedRecordSummaryResponse>> listSharedRecords() async {
    final response = await apiClient.get('/api/v1/doctor/shared-records');
    final data = response.data;
    if (data is List) {
      return data
          .map((item) => DoctorSharedRecordSummaryResponse.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from doctor shared records endpoint.',
    );
  }

  @override
  Future<DoctorSharedClinicalRecordsResponse> getSharedRecordDetail(String shareId) async {
    final response = await apiClient.get('/api/v1/doctor/shared-records/$shareId');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return DoctorSharedClinicalRecordsResponse.fromJson(data);
    }
    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_SERVER_RESPONSE',
      message: 'Unexpected payload returned from shared record detail endpoint.',
    );
  }
}
