import '../models/medical_history_model.dart';
import '../models/patient_profile_model.dart';

/// Abstract contract for patient profile and medical history remote data operations.
abstract class PatientRemoteDataSource {
  /// Fetches the authenticated patient's profile from `/api/v1/patient/profile`.
  Future<PatientProfileModel> getProfile();

  /// Updates permitted demographic fields via `PATCH /api/v1/patient/profile`.
  Future<PatientProfileModel> updateProfile(Map<String, dynamic> updates);

  /// Fetches the authenticated patient's medical history from `/api/v1/patient/medical-history`.
  /// Returns `null` if no medical history record is found (404).
  Future<MedicalHistoryModel?> getMedicalHistory({String? historyId});

  /// Creates or replaces a medical history record via `PUT /api/v1/patient/medical-history`.
  Future<MedicalHistoryModel> createOrReplaceMedicalHistory(
    MedicalHistoryCreateUpdate data, {
    String? historyId,
  });

  /// Partially updates a medical history record via `PATCH /api/v1/patient/medical-history`.
  Future<MedicalHistoryModel> patchMedicalHistory(
    MedicalHistoryPatch data, {
    String? historyId,
  });
}
