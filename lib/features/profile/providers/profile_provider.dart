import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../auth/models/auth_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/api_patient_remote_data_source.dart';
import '../data/fake_patient_remote_data_source.dart';
import '../data/patient_remote_data_source.dart';
import '../data/patient_repository.dart';
import '../models/medical_history_model.dart';
import '../models/patient_profile_model.dart';
import '../models/user_profile_model.dart';

/// Provider for the remote data source for patient profile and medical history.
final patientRemoteDataSourceProvider = Provider<PatientRemoteDataSource>((ref) {
  if (ApiConfig.isMockAuthEnabled) {
    return FakePatientRemoteDataSource();
  }
  final apiClient = ref.watch(apiClientProvider);
  return ApiPatientRemoteDataSource(apiClient: apiClient);
});

/// Provider for the patient repository.
final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  final remote = ref.watch(patientRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return PatientRepository(remoteDataSource: remote, authRepository: authRepo);
});

@immutable
class ProfileState {
  final PatientProfile? patientProfile;
  final PatientProfileModel? rawProfileModel;
  final DoctorProfile doctorProfile;
  final MedicalHistoryModel? medicalHistory;
  final bool isLoadingProfile;
  final bool isLoadingMedicalHistory;
  final bool isSaving;
  final String? profileError;
  final String? medicalHistoryError;
  final bool isMock;
  final NotificationPreferences notificationPreferences;
  final LanguagePreferences languagePreferences;
  final PrivacyConsentState privacyConsent;
  final DoctorConsultationPreferences doctorPreferences;
  final bool pmJayLinked;
  final bool biometricLock;
  final bool otpVaultAccess;

  const ProfileState({
    this.patientProfile,
    this.rawProfileModel,
    required this.doctorProfile,
    this.medicalHistory,
    this.isLoadingProfile = false,
    this.isLoadingMedicalHistory = false,
    this.isSaving = false,
    this.profileError,
    this.medicalHistoryError,
    this.isMock = false,
    required this.notificationPreferences,
    required this.languagePreferences,
    required this.privacyConsent,
    required this.doctorPreferences,
    this.pmJayLinked = false,
    this.biometricLock = true,
    this.otpVaultAccess = true,
  });

  /// Convenience getter for non-null patient profile fallback in mock/tests.
  PatientProfile get effectivePatientProfile =>
      patientProfile ?? ProfileNotifier.defaultPatient;

  ProfileState copyWith({
    PatientProfile? patientProfile,
    PatientProfileModel? rawProfileModel,
    DoctorProfile? doctorProfile,
    MedicalHistoryModel? medicalHistory,
    bool clearMedicalHistory = false,
    bool? isLoadingProfile,
    bool? isLoadingMedicalHistory,
    bool? isSaving,
    String? profileError,
    bool clearProfileError = false,
    String? medicalHistoryError,
    bool clearMedicalHistoryError = false,
    bool? isMock,
    NotificationPreferences? notificationPreferences,
    LanguagePreferences? languagePreferences,
    PrivacyConsentState? privacyConsent,
    DoctorConsultationPreferences? doctorPreferences,
    bool? pmJayLinked,
    bool? biometricLock,
    bool? otpVaultAccess,
  }) {
    return ProfileState(
      patientProfile: patientProfile ?? this.patientProfile,
      rawProfileModel: rawProfileModel ?? this.rawProfileModel,
      doctorProfile: doctorProfile ?? this.doctorProfile,
      medicalHistory: clearMedicalHistory ? null : (medicalHistory ?? this.medicalHistory),
      isLoadingProfile: isLoadingProfile ?? this.isLoadingProfile,
      isLoadingMedicalHistory: isLoadingMedicalHistory ?? this.isLoadingMedicalHistory,
      isSaving: isSaving ?? this.isSaving,
      profileError: clearProfileError ? null : (profileError ?? this.profileError),
      medicalHistoryError: clearMedicalHistoryError ? null : (medicalHistoryError ?? this.medicalHistoryError),
      isMock: isMock ?? this.isMock,
      notificationPreferences: notificationPreferences ?? this.notificationPreferences,
      languagePreferences: languagePreferences ?? this.languagePreferences,
      privacyConsent: privacyConsent ?? this.privacyConsent,
      doctorPreferences: doctorPreferences ?? this.doctorPreferences,
      pmJayLinked: pmJayLinked ?? this.pmJayLinked,
      biometricLock: biometricLock ?? this.biometricLock,
      otpVaultAccess: otpVaultAccess ?? this.otpVaultAccess,
    );
  }
}

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    final isMock = ApiConfig.isMockAuthEnabled;

    // Listen to authentication changes so login triggers profile/history fetch,
    // and logout clears them.
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!isMock && next.isAuthenticated && !(previous?.isAuthenticated ?? false)) {
        loadPatientProfile();
        loadMedicalHistory();
      } else if (!next.isAuthenticated && (previous?.isAuthenticated ?? false)) {
        state = state.copyWith(
          patientProfile: isMock ? _defaultPatient : null,
          clearMedicalHistory: true,
          clearProfileError: true,
          clearMedicalHistoryError: true,
        );
      }
    });

    PatientProfile? restoredPatient = isMock ? _defaultPatient : null;
    LanguagePreferences restoredLang = const LanguagePreferences();
    bool restoredPmJay = false;
    bool restoredBiometric = true;
    bool restoredOtpVault = true;

    final rawSaved = LocalStorageBridge.load('profile_prefs');
    if (rawSaved != null) {
      try {
        final m = jsonDecode(rawSaved) as Map<String, dynamic>;
        restoredLang = LanguagePreferences(
          appLanguage: m['appLanguage']?.toString() ?? 'English',
          voiceIntakeLanguage: m['voiceIntakeLanguage']?.toString() ?? 'Hindi & English (Bilingual)',
        );
        restoredPmJay = m['pmJayLinked'] == true;
        restoredBiometric = m['biometricLock'] is bool ? m['biometricLock'] as bool : true;
        restoredOtpVault = m['otpVaultAccess'] is bool ? m['otpVaultAccess'] as bool : true;
        if (isMock && m['patient'] is Map<String, dynamic>) {
          final pm = m['patient'] as Map<String, dynamic>;
          restoredPatient = _defaultPatient.copyWith(
            fullName: pm['fullName']?.toString(),
            email: pm['email']?.toString(),
            mobileNumber: pm['mobileNumber']?.toString(),
            gender: pm['gender']?.toString(),
            bloodGroup: pm['bloodGroup']?.toString(),
            address: pm['address']?.toString(),
            emergencyContactName: pm['emergencyContactName']?.toString(),
            emergencyContactPhone: pm['emergencyContactPhone']?.toString(),
            heightCm: (pm['heightCm'] as num?)?.toDouble(),
            weightKg: (pm['weightKg'] as num?)?.toDouble(),
          );
        }
      } catch (_) {}
    }

    return ProfileState(
      patientProfile: restoredPatient,
      doctorProfile: _defaultDoctor,
      isMock: isMock,
      notificationPreferences: const NotificationPreferences(),
      languagePreferences: restoredLang,
      privacyConsent: const PrivacyConsentState(),
      doctorPreferences: const DoctorConsultationPreferences(),
      pmJayLinked: restoredPmJay,
      biometricLock: restoredBiometric,
      otpVaultAccess: restoredOtpVault,
    );
  }

  void _savePrefsToLocal() {
    try {
      final p = state.patientProfile;
      final payload = {
        'appLanguage': state.languagePreferences.appLanguage,
        'voiceIntakeLanguage': state.languagePreferences.voiceIntakeLanguage,
        'pmJayLinked': state.pmJayLinked,
        'biometricLock': state.biometricLock,
        'otpVaultAccess': state.otpVaultAccess,
        if (p != null)
          'patient': {
            'fullName': p.fullName,
            'email': p.email,
            'mobileNumber': p.mobileNumber,
            'gender': p.gender,
            'bloodGroup': p.bloodGroup,
            'address': p.address,
            'emergencyContactName': p.emergencyContactName,
            'emergencyContactPhone': p.emergencyContactPhone,
            'heightCm': p.heightCm,
            'weightKg': p.weightKg,
          },
      };
      LocalStorageBridge.save('profile_prefs', jsonEncode(payload));
    } catch (_) {}
  }

  void setPmJayLinked(bool linked) {
    state = state.copyWith(pmJayLinked: linked);
    _savePrefsToLocal();
  }

  void setSecurityToggles({bool? biometricLock, bool? otpVaultAccess}) {
    state = state.copyWith(
      biometricLock: biometricLock ?? state.biometricLock,
      otpVaultAccess: otpVaultAccess ?? state.otpVaultAccess,
    );
    _savePrefsToLocal();
  }

  /// Fetches the authenticated patient profile from FastAPI.
  Future<bool> loadPatientProfile({bool force = false}) async {
    if (state.isLoadingProfile && !force) return false;

    if (state.isMock) {
      state = state.copyWith(
        patientProfile: state.patientProfile ?? _defaultPatient,
        isLoadingProfile: false,
        clearProfileError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoadingProfile: true,
      clearProfileError: true,
    );

    try {
      final repo = ref.read(patientRepositoryProvider);
      final model = await repo.getProfile();

      final knownAllergies = <String>[];
      final chronicConditions = <String>[];
      if (state.medicalHistory != null) {
        if (state.medicalHistory!.category == MedicalHistoryCategories.allergy) {
          knownAllergies.add(state.medicalHistory!.title);
        } else if (state.medicalHistory!.category == MedicalHistoryCategories.chronicCondition) {
          chronicConditions.add(state.medicalHistory!.title);
        }
      }

      state = state.copyWith(
        rawProfileModel: model,
        patientProfile: model.toPatientProfile(
          knownAllergies: knownAllergies,
          chronicConditions: chronicConditions,
        ),
        isLoadingProfile: false,
        clearProfileError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingProfile: false,
        profileError: e.isNotFound
            ? 'No patient profile found. Please complete profile setup with your clinic.'
            : e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoadingProfile: false,
        profileError: 'Unable to connect to MediAssist backend. Please verify your connection.',
      );
      return false;
    }
  }

  /// Fetches the authenticated patient's medical history record from FastAPI.
  Future<bool> loadMedicalHistory({String? historyId}) async {
    if (state.isLoadingMedicalHistory) return false;

    if (state.isMock) {
      state = state.copyWith(
        isLoadingMedicalHistory: false,
        clearMedicalHistoryError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoadingMedicalHistory: true,
      clearMedicalHistoryError: true,
    );

    try {
      final repo = ref.read(patientRepositoryProvider);
      final history = await repo.getMedicalHistory(historyId: historyId);

      // If history exists, also reflect into patientProfile lists
      PatientProfile? updatedProfile = state.patientProfile;
      if (updatedProfile != null && history != null) {
        final allergies = List<String>.from(updatedProfile.knownAllergies);
        final conditions = List<String>.from(updatedProfile.chronicConditions);

        if (history.category == MedicalHistoryCategories.allergy && !allergies.contains(history.title)) {
          allergies.add(history.title);
        } else if (history.category == MedicalHistoryCategories.chronicCondition && !conditions.contains(history.title)) {
          conditions.add(history.title);
        }
        updatedProfile = updatedProfile.copyWith(
          knownAllergies: allergies,
          chronicConditions: conditions,
        );
      }

      state = state.copyWith(
        medicalHistory: history,
        clearMedicalHistory: history == null,
        patientProfile: updatedProfile,
        isLoadingMedicalHistory: false,
        clearMedicalHistoryError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingMedicalHistory: false,
        medicalHistoryError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoadingMedicalHistory: false,
        medicalHistoryError: 'Failed to retrieve medical history.',
      );
      return false;
    }
  }

  /// Updates supported profile fields via `PATCH /api/v1/patient/profile`.
  Future<bool> updatePatientProfileApi(Map<String, dynamic> updates) async {
    state = state.copyWith(isSaving: true, clearProfileError: true);

    if (state.isMock) {
      final current = state.patientProfile ?? _defaultPatient;
      final updated = current.copyWith(
        fullName: updates['full_name'] as String?,
        dateOfBirth: updates['date_of_birth'] != null
            ? DateTime.parse(updates['date_of_birth'] as String)
            : null,
        gender: updates['gender'] != null
            ? '${(updates['gender'] as String)[0].toUpperCase()}${(updates['gender'] as String).substring(1)}'
            : null,
        bloodGroup: updates['blood_group'] as String?,
        emergencyContactName: updates['emergency_contact_name'] as String?,
        emergencyContactPhone: updates['emergency_contact_phone'] as String?,
      );
      state = state.copyWith(
        patientProfile: updated,
        isSaving: false,
      );
      return true;
    }

    try {
      final repo = ref.read(patientRepositoryProvider);
      final updatedModel = await repo.updateProfile(updates);

      state = state.copyWith(
        rawProfileModel: updatedModel,
        patientProfile: updatedModel.toPatientProfile(
          knownAllergies: state.patientProfile?.knownAllergies ?? const [],
          chronicConditions: state.patientProfile?.chronicConditions ?? const [],
        ),
        isSaving: false,
        clearProfileError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSaving: false,
        profileError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        profileError: 'Failed to update profile. Please try again.',
      );
      return false;
    }
  }

  /// Saves (creates or replaces) a medical history entry via `PUT /api/v1/patient/medical-history`.
  Future<bool> saveMedicalHistory(
    MedicalHistoryCreateUpdate history, {
    String? historyId,
  }) async {
    state = state.copyWith(isSaving: true, clearMedicalHistoryError: true);

    if (state.isMock) {
      final mockModel = MedicalHistoryModel(
        id: historyId ?? 'h0a80123-mock-entry',
        patientId: 'c0a80123-mock-patient',
        category: history.category,
        title: history.title,
        description: history.description,
        severity: history.severity,
        onsetDate: history.onsetDate,
        isActive: history.isActive,
        metadata: history.metadata,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(
        medicalHistory: mockModel,
        isSaving: false,
      );
      return true;
    }

    try {
      final repo = ref.read(patientRepositoryProvider);
      final saved = await repo.createOrReplaceMedicalHistory(history, historyId: historyId);

      state = state.copyWith(
        medicalHistory: saved,
        isSaving: false,
        clearMedicalHistoryError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSaving: false,
        medicalHistoryError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        medicalHistoryError: 'Failed to save medical history.',
      );
      return false;
    }
  }

  /// Partially updates a medical history entry via `PATCH /api/v1/patient/medical-history`.
  Future<bool> patchMedicalHistory(
    MedicalHistoryPatch patch, {
    String? historyId,
  }) async {
    state = state.copyWith(isSaving: true, clearMedicalHistoryError: true);

    if (state.isMock) {
      final current = state.medicalHistory;
      if (current != null) {
        final patched = MedicalHistoryModel(
          id: current.id,
          patientId: current.patientId,
          category: patch.category ?? current.category,
          title: patch.title ?? current.title,
          description: patch.description ?? current.description,
          severity: patch.severity ?? current.severity,
          onsetDate: patch.onsetDate ?? current.onsetDate,
          isActive: patch.isActive ?? current.isActive,
          metadata: patch.metadata ?? current.metadata,
          createdAt: current.createdAt,
          updatedAt: DateTime.now(),
        );
        state = state.copyWith(
          medicalHistory: patched,
          isSaving: false,
        );
      }
      return true;
    }

    try {
      final repo = ref.read(patientRepositoryProvider);
      final patched = await repo.patchMedicalHistory(patch, historyId: historyId);

      state = state.copyWith(
        medicalHistory: patched,
        isSaving: false,
        clearMedicalHistoryError: true,
      );
      loadMedicalHistory();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSaving: false,
        medicalHistoryError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSaving: false,
        medicalHistoryError: 'Failed to update medical history.',
      );
      return false;
    }
  }

  void clearErrors() {
    state = state.copyWith(
      clearProfileError: true,
      clearMedicalHistoryError: true,
    );
  }

  // --- Patient Updates (In-Memory Helper) ---
  void updatePatientProfile({
    String? fullName,
    String? email,
    String? mobileNumber,
    String? gender,
    DateTime? dateOfBirth,
    String? bloodGroup,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? address,
    double? heightCm,
    double? weightKg,
  }) {
    final current = state.patientProfile ?? _defaultPatient;
    state = state.copyWith(
      patientProfile: current.copyWith(
        fullName: fullName,
        email: email,
        mobileNumber: mobileNumber,
        gender: gender,
        dateOfBirth: dateOfBirth,
        bloodGroup: bloodGroup,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
        address: address,
        heightCm: heightCm,
        weightKg: weightKg,
      ),
    );
    _savePrefsToLocal();
  }

  // --- Doctor Updates ---
  void updateDoctorProfile({
    String? fullName,
    String? registrationNumber,
    String? qualifications,
    String? hospitalName,
    String? consultationRoom,
    String? opdTiming,
    String? mobileNumber,
    String? email,
  }) {
    state = state.copyWith(
      doctorProfile: state.doctorProfile.copyWith(
        fullName: fullName,
        registrationNumber: registrationNumber,
        qualifications: qualifications,
        hospitalName: hospitalName,
        consultationRoom: consultationRoom,
        opdTiming: opdTiming,
        mobileNumber: mobileNumber,
        email: email,
      ),
    );
  }

  // --- Notifications ---
  void updateNotificationPreferences({
    bool? queueTurnAlerts,
    bool? pillReminders,
    bool? labReportAlerts,
    bool? whatsappAlerts,
    bool? smsAlerts,
    bool? emailDigest,
  }) {
    state = state.copyWith(
      notificationPreferences: state.notificationPreferences.copyWith(
        queueTurnAlerts: queueTurnAlerts,
        pillReminders: pillReminders,
        labReportAlerts: labReportAlerts,
        whatsappAlerts: whatsappAlerts,
        smsAlerts: smsAlerts,
        emailDigest: emailDigest,
      ),
    );
  }

  // --- Language Preferences ---
  void setAppLanguage(String language) {
    state = state.copyWith(
      languagePreferences: state.languagePreferences.copyWith(appLanguage: language),
    );
    _savePrefsToLocal();
  }

  void setVoiceLanguage(String language) {
    state = state.copyWith(
      languagePreferences: state.languagePreferences.copyWith(voiceIntakeLanguage: language),
    );
    _savePrefsToLocal();
  }

  // --- Privacy & Consent ---
  void updatePrivacyConsent({
    bool? abhaGatewayConsent,
    bool? aiVoiceProcessingConsent,
    bool? anonymizedResearchConsent,
    bool? autoRevokeDoctorQr,
  }) {
    state = state.copyWith(
      privacyConsent: state.privacyConsent.copyWith(
        abhaGatewayConsent: abhaGatewayConsent,
        aiVoiceProcessingConsent: aiVoiceProcessingConsent,
        anonymizedResearchConsent: anonymizedResearchConsent,
        autoRevokeDoctorQr: autoRevokeDoctorQr,
      ),
    );
  }

  // --- Doctor Preferences ---
  void updateDoctorPreferences({
    int? consultationSlotMinutes,
    bool? autoAdvanceQueue,
    bool? autoExpandSoapSummary,
    bool? playVoiceTranscript,
    bool? notifyEmergencyIntake,
  }) {
    state = state.copyWith(
      doctorPreferences: state.doctorPreferences.copyWith(
        consultationSlotMinutes: consultationSlotMinutes,
        autoAdvanceQueue: autoAdvanceQueue,
        autoExpandSoapSummary: autoExpandSoapSummary,
        playVoiceTranscript: playVoiceTranscript,
        notifyEmergencyIntake: notifyEmergencyIntake,
      ),
    );
  }

  static PatientProfile get defaultPatient => _defaultPatient;

  static final PatientProfile _defaultPatient = PatientProfile(
    id: 'PAT-LOCAL-01',
    fullName: 'Patient',
    mobileNumber: '',
    email: '',
    gender: 'Other',
    dateOfBirth: DateTime(2000, 1, 1),
    bloodGroup: 'O+',
    abhaId: 'Not linked',
    abhaAddress: 'Not linked',
    emergencyContactName: '',
    emergencyContactPhone: '',
    address: '',
    knownAllergies: const [],
    chronicConditions: const [],
    heightCm: 0.0,
    weightKg: 0.0,
  );

  static const DoctorProfile _defaultDoctor = DoctorProfile(
    id: 'DOC-LOCAL-01',
    fullName: 'Doctor',
    registrationNumber: '',
    specialty: 'General Medicine',
    qualifications: '',
    hospitalName: 'MediAssist OPD',
    consultationRoom: '',
    opdTiming: '',
    yearsOfExperience: 0,
    mobileNumber: '',
    email: '',
    isSignatureVerified: false,
  );
}

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(() {
  return ProfileNotifier();
});

/// Alias conforming to Riverpod notifier naming standards and integration requirements.
final profileNotifierProvider = profileProvider;
