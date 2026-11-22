import '../../../core/network/api_exception.dart';
import '../models/medical_history_model.dart';
import '../models/patient_profile_model.dart';
import 'patient_remote_data_source.dart';

/// Testable fake implementation of [PatientRemoteDataSource] for offline and widget testing.
class FakePatientRemoteDataSource implements PatientRemoteDataSource {
  bool shouldFailProfile;
  bool shouldFailHistory;
  bool shouldReturnEmptyHistory;
  bool shouldThrow401;
  bool shouldThrow403;

  PatientProfileModel? currentProfile;
  MedicalHistoryModel? currentHistory;

  FakePatientRemoteDataSource({
    this.shouldFailProfile = false,
    this.shouldFailHistory = false,
    this.shouldReturnEmptyHistory = false,
    this.shouldThrow401 = false,
    this.shouldThrow403 = false,
    PatientProfileModel? initialProfile,
    MedicalHistoryModel? initialHistory,
  })  : currentProfile = initialProfile ?? _createDefaultProfile(),
        currentHistory = initialHistory ?? _createDefaultHistory();

  static PatientProfileModel _createDefaultProfile() {
    return PatientProfileModel(
      id: 'c0a80123-0000-0000-0000-000000000001',
      userId: 'usr-dev-hamza-1234',
      phoneNumber: '+919955739705',
      role: 'patient',
      isActive: true,
      fullName: 'HAMZALI KHAN',
      dateOfBirth: DateTime(2004, 8, 15),
      gender: 'male',
      bloodGroup: 'O+',
      emergencyContactName: 'Fatima Khan (Mother)',
      emergencyContactPhone: '+919845012345',
      addressCity: 'Bengaluru',
      addressState: 'Karnataka',
      addressPincode: '560103',
      abhaAddress: 'hamza@abdm',
      abhaNumber: '91-8842-1920-4921',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  static MedicalHistoryModel _createDefaultHistory() {
    return MedicalHistoryModel(
      id: 'h0a80123-0000-0000-0000-000000000001',
      patientId: 'c0a80123-0000-0000-0000-000000000001',
      category: MedicalHistoryCategories.chronicCondition,
      title: 'Hypertension',
      description: 'Primary hypertension managed with lifestyle and medication.',
      severity: MedicalHistorySeverities.moderate,
      onsetDate: DateTime(2021, 6, 15),
      isActive: true,
      source: 'patient_reported',
      reviewStatus: 'unreviewed',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  void _checkAuthErrors() {
    if (shouldThrow401) {
      throw const ApiException(
        statusCode: 401,
        errorCode: 'TOKEN_EXPIRED',
        message: 'Signature has expired.',
      );
    }
    if (shouldThrow403) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'FORBIDDEN',
        message: 'Forbidden: Insufficient privileges.',
      );
    }
  }

  @override
  Future<PatientProfileModel> getProfile() async {
    _checkAuthErrors();
    if (shouldFailProfile) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'SERVER_ERROR',
        message: 'Internal server error while retrieving profile.',
      );
    }
    if (currentProfile == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'PROFILE_NOT_FOUND',
        message: 'No patient profile found for this account.',
      );
    }
    return currentProfile!;
  }

  @override
  Future<PatientProfileModel> updateProfile(Map<String, dynamic> updates) async {
    _checkAuthErrors();
    if (shouldFailProfile) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'VALIDATION_ERROR',
        message: 'Invalid profile update parameters provided.',
      );
    }
    final existing = currentProfile ?? _createDefaultProfile();
    final updated = PatientProfileModel(
      id: existing.id,
      userId: existing.userId,
      phoneNumber: existing.phoneNumber,
      role: existing.role,
      isActive: existing.isActive,
      fullName: updates['full_name']?.toString() ?? existing.fullName,
      dateOfBirth: updates['date_of_birth'] != null
          ? DateTime.parse(updates['date_of_birth'].toString())
          : existing.dateOfBirth,
      gender: updates['gender']?.toString() ?? existing.gender,
      bloodGroup: updates.containsKey('blood_group') ? updates['blood_group']?.toString() : existing.bloodGroup,
      emergencyContactName: updates.containsKey('emergency_contact_name')
          ? updates['emergency_contact_name']?.toString()
          : existing.emergencyContactName,
      emergencyContactPhone: updates.containsKey('emergency_contact_phone')
          ? updates['emergency_contact_phone']?.toString()
          : existing.emergencyContactPhone,
      addressCity: updates.containsKey('address_city') ? updates['address_city']?.toString() : existing.addressCity,
      addressState: updates.containsKey('address_state') ? updates['address_state']?.toString() : existing.addressState,
      addressPincode: updates.containsKey('address_pincode') ? updates['address_pincode']?.toString() : existing.addressPincode,
      abhaAddress: updates.containsKey('abha_address') ? updates['abha_address']?.toString() : existing.abhaAddress,
      abhaNumber: updates.containsKey('abha_number') ? updates['abha_number']?.toString() : existing.abhaNumber,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    currentProfile = updated;
    return updated;
  }

  @override
  Future<MedicalHistoryModel?> getMedicalHistory({String? historyId}) async {
    _checkAuthErrors();
    if (shouldFailHistory) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'SERVER_ERROR',
        message: 'Internal server error while retrieving medical history.',
      );
    }
    if (shouldReturnEmptyHistory) {
      return null;
    }
    return currentHistory;
  }

  @override
  Future<MedicalHistoryModel> createOrReplaceMedicalHistory(
    MedicalHistoryCreateUpdate data, {
    String? historyId,
  }) async {
    _checkAuthErrors();
    if (shouldFailHistory) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'VALIDATION_ERROR',
        message: 'Invalid medical history parameters provided.',
      );
    }
    shouldReturnEmptyHistory = false;
    final created = MedicalHistoryModel(
      id: historyId ?? 'h0a80123-0000-0000-0000-000000000002',
      patientId: currentProfile?.id ?? 'c0a80123-0000-0000-0000-000000000001',
      category: data.category,
      title: data.title,
      description: data.description,
      severity: data.severity,
      onsetDate: data.onsetDate,
      isActive: data.isActive,
      source: 'patient_reported',
      reviewStatus: 'unreviewed',
      metadata: data.metadata,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    currentHistory = created;
    return created;
  }

  @override
  Future<MedicalHistoryModel> patchMedicalHistory(
    MedicalHistoryPatch data, {
    String? historyId,
  }) async {
    _checkAuthErrors();
    if (shouldFailHistory) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'VALIDATION_ERROR',
        message: 'Invalid medical history patch parameters provided.',
      );
    }
    final existing = currentHistory ?? _createDefaultHistory();
    final patched = MedicalHistoryModel(
      id: existing.id,
      patientId: existing.patientId,
      category: data.category ?? existing.category,
      title: data.title ?? existing.title,
      description: data.description ?? existing.description,
      severity: data.severity ?? existing.severity,
      onsetDate: data.onsetDate ?? existing.onsetDate,
      isActive: data.isActive ?? existing.isActive,
      source: existing.source,
      reviewStatus: existing.reviewStatus,
      reviewedByDoctorId: existing.reviewedByDoctorId,
      metadata: data.metadata ?? existing.metadata,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    currentHistory = patched;
    return patched;
  }
}
