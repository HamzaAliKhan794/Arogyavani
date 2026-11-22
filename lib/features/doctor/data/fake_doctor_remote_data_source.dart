import '../../../core/network/api_exception.dart';
import '../models/doctor_models.dart';
import 'doctor_remote_data_source.dart';

/// Hermetic test double implementing [DoctorRemoteDataSource] for testing and offline evaluation.
class FakeDoctorRemoteDataSource implements DoctorRemoteDataSource {
  DoctorProfileResponse profile;
  ApiException? simulatedException;

  int getProfileCallCount = 0;
  int updateProfileCallCount = 0;
  int getVerificationStatusCallCount = 0;
  int redeemShareCallCount = 0;
  int listSharedRecordsCallCount = 0;
  int getSharedRecordDetailCallCount = 0;

  final Map<String, Map<String, dynamic>> _tokens = {}; // raw_token -> token metadata
  final List<DoctorSharedRecordSummaryResponse> _sharedRecords = [];
  final Map<String, DoctorSharedClinicalRecordsResponse> _clinicalRecords = {};

  FakeDoctorRemoteDataSource({
    DoctorProfileResponse? initialProfile,
  }) : profile = initialProfile ?? _createDefaultVerifiedDoctor() {
    _seedDefaultData();
  }

  static DoctorProfileResponse _createDefaultVerifiedDoctor() {
    final now = DateTime.now().toUtc();
    return DoctorProfileResponse(
      id: '00000000-0000-0000-0000-000000000001',
      userId: 'doc-user-1',
      phoneNumber: '+919123456789',
      role: 'doctor',
      isActive: true,
      fullName: 'Dr. Rajesh Sharma, MD',
      specialization: 'General Medicine',
      medicalRegistrationNumber: 'MCI-88421-DEL',
      medicalCouncilName: 'Delhi Medical Council',
      qualificationDegrees: 'MBBS, MD (Medicine)',
      yearsOfExperience: 14,
      clinicHospitalAffiliation: 'Apollo Clinic, Bengaluru',
      verificationStatus: DoctorVerificationStatuses.verified,
      isVerified: true,
      verifiedAt: now.subtract(const Duration(days: 90)),
      verificationNotes: 'Verified via National Medical Council Portal registry.',
      verificationProvider: 'nmcn_national_registry',
      createdAt: now.subtract(const Duration(days: 120)),
      updatedAt: now.subtract(const Duration(days: 10)),
    );
  }

  void _seedDefaultData() {
    final now = DateTime.now().toUtc();
    final defaultShareId = 'share-default-001';
    final patientId = 'patient-hamzali-001';

    // Seed a valid token for testing
    _tokens['valid_qr_token_test_123'] = {
      'share_id': defaultShareId,
      'patient_id': patientId,
      'doctor_id': profile.id,
      'share_scope': 'full_summary',
      'pin': '1234',
      'status': 'active',
      'is_expired': false,
      'is_revoked': false,
      'is_redeemed': false,
    };

    // Seed simulated scan token for phase6 / integration tests
    _tokens['Token #12'] = {
      'share_id': defaultShareId,
      'patient_id': patientId,
      'doctor_id': profile.id,
      'share_scope': 'full_summary',
      'pin': 'AV-4892',
      'status': 'active',
      'is_expired': false,
      'is_revoked': false,
      'is_redeemed': false,
    };
    _tokens['SES-9955-4892'] = {
      'share_id': defaultShareId,
      'patient_id': patientId,
      'doctor_id': profile.id,
      'share_scope': 'full_summary',
      'pin': 'AV-4892',
      'status': 'active',
      'is_expired': false,
      'is_revoked': false,
      'is_redeemed': false,
    };

    // Seed expired token
    _tokens['expired_qr_token_test_456'] = {
      'share_id': 'share-expired-002',
      'patient_id': patientId,
      'doctor_id': profile.id,
      'share_scope': 'full_summary',
      'status': 'expired',
      'is_expired': true,
      'is_revoked': false,
      'is_redeemed': false,
    };

    // Seed revoked token
    _tokens['revoked_qr_token_test_789'] = {
      'share_id': 'share-revoked-003',
      'patient_id': patientId,
      'doctor_id': profile.id,
      'share_scope': 'full_summary',
      'status': 'revoked',
      'is_expired': false,
      'is_revoked': true,
      'is_redeemed': false,
    };

    // Seed redeemed share
    final summary = DoctorSharedRecordSummaryResponse(
      shareId: defaultShareId,
      patientId: patientId,
      shareScope: 'full_summary',
      status: 'redeemed',
      sessionValidUntil: now.add(const Duration(hours: 23)),
      redeemedAt: now.subtract(const Duration(hours: 1)),
      createdAt: now.subtract(const Duration(hours: 1, minutes: 10)),
    );
    _sharedRecords.add(summary);

    _clinicalRecords[defaultShareId] = DoctorSharedClinicalRecordsResponse(
      shareId: defaultShareId,
      patientId: patientId,
      shareScope: 'full_summary',
      sessionValidUntil: now.add(const Duration(hours: 23)),
      patientProfile: {
        'id': patientId,
        'full_name': 'HAMZALI KHAN',
        'gender': 'male',
        'blood_group': 'B+',
        'date_of_birth': '2004-05-15',
        'phone_number': '+91 9955739705',
      },
      medicalHistory: [
        {
          'id': 'hist-1',
          'category': 'chronic_condition',
          'title': 'Mild Seasonal Asthma',
          'is_active': true,
        },
      ],
      prescriptions: [
        {
          'id': 'rx-1',
          'doctor_name': 'Dr. Sharma',
          'medication_name': 'Paracetamol 650mg',
          'frequency': 'Twice Daily',
        },
      ],
      clinicalSummaries: [
        {
          'id': 'sum-1',
          'chief_complaint': 'Moderate fever and general body pain for 3 days',
          'summary_state': 'finalized',
        },
      ],
    );
  }

  void addToken({
    required String rawToken,
    required String shareId,
    required String patientId,
    String? pin,
    String? doctorId,
    bool isExpired = false,
    bool isRevoked = false,
    bool isRedeemed = false,
  }) {
    _tokens[rawToken] = {
      'share_id': shareId,
      'patient_id': patientId,
      'doctor_id': doctorId ?? profile.id,
      'share_scope': 'full_summary',
      'pin': pin,
      'status': isRevoked ? 'revoked' : (isExpired ? 'expired' : (isRedeemed ? 'redeemed' : 'active')),
      'is_expired': isExpired,
      'is_revoked': isRevoked,
      'is_redeemed': isRedeemed,
    };
  }

  @override
  Future<DoctorProfileResponse> getProfile() async {
    getProfileCallCount++;
    if (simulatedException != null) throw simulatedException!;
    return profile;
  }

  @override
  Future<DoctorProfileResponse> updateProfile(DoctorProfileUpdate update) async {
    updateProfileCallCount++;
    if (simulatedException != null) throw simulatedException!;

    if (profile.verificationStatus == DoctorVerificationStatuses.suspended) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'DOCTOR_SUSPENDED',
        message: 'Suspended doctor accounts are prohibited from updating profile information.',
      );
    }

    if (!profile.isActive) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'ACCOUNT_DEACTIVATED',
        message: 'User account is deactivated. Access is denied.',
      );
    }

    profile = DoctorProfileResponse(
      id: profile.id,
      userId: profile.userId,
      phoneNumber: profile.phoneNumber,
      role: profile.role,
      isActive: profile.isActive,
      fullName: update.fullName ?? profile.fullName,
      specialization: update.specialization ?? profile.specialization,
      medicalRegistrationNumber: profile.medicalRegistrationNumber,
      medicalCouncilName: profile.medicalCouncilName,
      qualificationDegrees: update.qualificationDegrees ?? profile.qualificationDegrees,
      yearsOfExperience: update.yearsOfExperience ?? profile.yearsOfExperience,
      clinicHospitalAffiliation: update.clinicHospitalAffiliation ?? profile.clinicHospitalAffiliation,
      verificationStatus: profile.verificationStatus,
      isVerified: profile.isVerified,
      verifiedAt: profile.verifiedAt,
      verificationNotes: profile.verificationNotes,
      verificationProvider: profile.verificationProvider,
      createdAt: profile.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );

    return profile;
  }

  @override
  Future<DoctorVerificationStatusResponse> getVerificationStatus() async {
    getVerificationStatusCallCount++;
    if (simulatedException != null) throw simulatedException!;

    return DoctorVerificationStatusResponse(
      doctorId: profile.id,
      userId: profile.userId,
      fullName: profile.fullName,
      medicalRegistrationNumber: profile.medicalRegistrationNumber,
      medicalCouncilName: profile.medicalCouncilName,
      verificationStatus: profile.verificationStatus,
      isVerified: profile.isVerified,
      verifiedAt: profile.verifiedAt,
      verificationNotes: profile.verificationNotes,
      verificationProvider: profile.verificationProvider,
      createdAt: profile.createdAt,
    );
  }

  @override
  Future<DoctorShareRedeemResponse> redeemShare(DoctorShareRedeemRequest request) async {
    redeemShareCallCount++;
    if (simulatedException != null) throw simulatedException!;

    // 1. Check doctor verification
    if (profile.verificationStatus != DoctorVerificationStatuses.verified) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'DOCTOR_NOT_VERIFIED',
        message: 'Doctor credentials must be verified before redeeming clinical shares.',
      );
    }

    // 2. Lookup token
    final tokenData = _tokens[request.qrToken];
    if (tokenData == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SHARE_NOT_FOUND',
        message: 'Record share token was not found or is invalid.',
      );
    }

    // 3. Check revocation
    if (tokenData['is_revoked'] == true || tokenData['status'] == 'revoked') {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'SHARE_REVOKED',
        message: 'Record share was revoked by the patient.',
      );
    }

    // 4. Check expiration
    if (tokenData['is_expired'] == true || tokenData['status'] == 'expired') {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'SHARE_EXPIRED',
        message: 'Record share token has expired. QR tokens must be redeemed within 15 minutes.',
      );
    }

    // 5. Check single-use
    if (tokenData['is_redeemed'] == true || tokenData['status'] == 'redeemed') {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'SHARE_ALREADY_REDEEMED',
        message: 'Single-use QR share token has already been redeemed.',
      );
    }

    // 6. Check recipient doctor
    final targetDocId = tokenData['doctor_id'] as String?;
    if (targetDocId != null && targetDocId != profile.id) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'WRONG_DOCTOR_RECIPIENT',
        message: 'This record share was addressed to a different doctor.',
      );
    }

    // 7. Check PIN
    final requiredPin = tokenData['pin'] as String?;
    if (requiredPin != null && requiredPin.isNotEmpty) {
      if (request.pin == null || request.pin != requiredPin) {
        throw const ApiException(
          statusCode: 403,
          errorCode: 'INVALID_SHARE_PIN',
          message: 'Invalid PIN provided for protected record share.',
        );
      }
    }

    // Mark as redeemed
    tokenData['status'] = 'redeemed';
    tokenData['is_redeemed'] = true;

    final now = DateTime.now().toUtc();
    final validUntil = now.add(const Duration(hours: 24));
    final shareId = tokenData['share_id'] as String;
    final patientId = tokenData['patient_id'] as String;

    final summary = DoctorSharedRecordSummaryResponse(
      shareId: shareId,
      patientId: patientId,
      shareScope: tokenData['share_scope'] as String,
      status: 'redeemed',
      sessionValidUntil: validUntil,
      redeemedAt: now,
      createdAt: now.subtract(const Duration(minutes: 5)),
    );
    _sharedRecords.insert(0, summary);

    return DoctorShareRedeemResponse(
      shareId: shareId,
      patientId: patientId,
      doctorId: profile.id,
      shareScope: tokenData['share_scope'] as String,
      status: 'redeemed',
      sessionValidUntil: validUntil,
      redeemedAt: now,
      message: 'QR share successfully redeemed. Clinic session valid for up to 24 hours.',
    );
  }

  @override
  Future<List<DoctorSharedRecordSummaryResponse>> listSharedRecords() async {
    listSharedRecordsCallCount++;
    if (simulatedException != null) throw simulatedException!;
    return _sharedRecords;
  }

  @override
  Future<DoctorSharedClinicalRecordsResponse> getSharedRecordDetail(String shareId) async {
    getSharedRecordDetailCallCount++;
    if (simulatedException != null) throw simulatedException!;

    final record = _clinicalRecords[shareId];
    if (record == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SHARE_NOT_FOUND',
        message: 'Record share was not found.',
      );
    }
    return record;
  }
}
