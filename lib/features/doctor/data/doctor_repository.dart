import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../models/doctor_models.dart';
import 'doctor_remote_data_source.dart';

/// Repository coordinating Doctor API operations, providing transparent 401 session recovery
/// and strict 403 access control.
class DoctorRepository {
  final DoctorRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  DoctorRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      // 403 Forbidden must NOT trigger token refresh retry; rethrow immediately
      if (e.isForbidden) {
        rethrow;
      }

      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Retrieves the authenticated doctor's professional profile.
  Future<DoctorProfileResponse> getProfile() {
    return _executeWithRefresh(() => remoteDataSource.getProfile());
  }

  /// Updates permitted professional fields on the doctor profile.
  Future<DoctorProfileResponse> updateProfile(DoctorProfileUpdate update) {
    return _executeWithRefresh(() => remoteDataSource.updateProfile(update));
  }

  /// Inspects the doctor's council verification status.
  Future<DoctorVerificationStatusResponse> getVerificationStatus() {
    return _executeWithRefresh(() => remoteDataSource.getVerificationStatus());
  }

  /// Redeems a patient single-use QR token into an active 24-hour clinic session.
  Future<DoctorShareRedeemResponse> redeemShare(DoctorShareRedeemRequest request) {
    return _executeWithRefresh(() => remoteDataSource.redeemShare(request));
  }

  /// Lists active patient record shares accessible to the doctor.
  Future<List<DoctorSharedRecordSummaryResponse>> listSharedRecords() {
    return _executeWithRefresh(() => remoteDataSource.listSharedRecords());
  }

  /// Retrieves clinical records permitted under an active share grant.
  Future<DoctorSharedClinicalRecordsResponse> getSharedRecordDetail(String shareId) {
    return _executeWithRefresh(() => remoteDataSource.getSharedRecordDetail(shareId));
  }
}
