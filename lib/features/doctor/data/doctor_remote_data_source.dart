import '../models/doctor_models.dart';

/// Abstract contract for Doctor API operations.
abstract class DoctorRemoteDataSource {
  /// GET /api/v1/doctor/profile
  Future<DoctorProfileResponse> getProfile();

  /// PATCH /api/v1/doctor/profile
  Future<DoctorProfileResponse> updateProfile(DoctorProfileUpdate update);

  /// GET /api/v1/doctor/verification-status
  Future<DoctorVerificationStatusResponse> getVerificationStatus();

  /// POST /api/v1/doctor/shares/redeem
  Future<DoctorShareRedeemResponse> redeemShare(DoctorShareRedeemRequest request);

  /// GET /api/v1/doctor/shared-records
  Future<List<DoctorSharedRecordSummaryResponse>> listSharedRecords();

  /// GET /api/v1/doctor/shared-records/{shareId}
  Future<DoctorSharedClinicalRecordsResponse> getSharedRecordDetail(String shareId);
}
