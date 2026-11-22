import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../models/medical_history_model.dart';
import '../models/patient_profile_model.dart';
import 'patient_remote_data_source.dart';

/// Repository coordinating patient profile and medical history data operations,
/// providing transparent 401 session refresh retries.
class PatientRepository {
  final PatientRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  PatientRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        // Attempt silent session restoration / refresh
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          // Retry the operation once with the refreshed credentials
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Fetches the authenticated patient profile.
  Future<PatientProfileModel> getProfile() {
    return _executeWithRefresh(() => remoteDataSource.getProfile());
  }

  /// Updates permitted demographic fields of the authenticated patient.
  Future<PatientProfileModel> updateProfile(Map<String, dynamic> updates) {
    return _executeWithRefresh(() => remoteDataSource.updateProfile(updates));
  }

  /// Fetches the authenticated patient's medical history (or null if 404).
  Future<MedicalHistoryModel?> getMedicalHistory({String? historyId}) {
    return _executeWithRefresh(
      () => remoteDataSource.getMedicalHistory(historyId: historyId),
    );
  }

  /// Creates or replaces a medical history record.
  Future<MedicalHistoryModel> createOrReplaceMedicalHistory(
    MedicalHistoryCreateUpdate data, {
    String? historyId,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.createOrReplaceMedicalHistory(data, historyId: historyId),
    );
  }

  /// Partially updates a medical history record.
  Future<MedicalHistoryModel> patchMedicalHistory(
    MedicalHistoryPatch data, {
    String? historyId,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.patchMedicalHistory(data, historyId: historyId),
    );
  }
}
