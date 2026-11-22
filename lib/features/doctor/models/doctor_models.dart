import 'package:flutter/foundation.dart';

/// Doctor credential council verification states
class DoctorVerificationStatuses {
  static const String pending = 'pending';
  static const String verified = 'verified';
  static const String rejected = 'rejected';
  static const String suspended = 'suspended';

  static String toDisplayLabel(String status) {
    switch (status.toLowerCase()) {
      case verified:
        return 'Verified Active';
      case pending:
        return 'Pending Review';
      case rejected:
        return 'Verification Rejected';
      case suspended:
        return 'Account Suspended';
      default:
        return status;
    }
  }
}

/// Permitted update payload for doctor profile.
/// Protected council verification attributes are excluded and cannot be updated.
@immutable
class DoctorProfileUpdate {
  final String? fullName;
  final String? specialization;
  final String? qualificationDegrees;
  final int? yearsOfExperience;
  final String? clinicHospitalAffiliation;

  const DoctorProfileUpdate({
    this.fullName,
    this.specialization,
    this.qualificationDegrees,
    this.yearsOfExperience,
    this.clinicHospitalAffiliation,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (fullName != null) map['full_name'] = fullName;
    if (specialization != null) map['specialization'] = specialization;
    if (qualificationDegrees != null) map['qualification_degrees'] = qualificationDegrees;
    if (yearsOfExperience != null) map['years_of_experience'] = yearsOfExperience;
    if (clinicHospitalAffiliation != null) map['clinic_hospital_affiliation'] = clinicHospitalAffiliation;
    return map;
  }
}

/// Authenticated doctor profile returned from GET/PATCH /api/v1/doctor/profile.
@immutable
class DoctorProfileResponse {
  final String id;
  final String userId;
  final String? phoneNumber;
  final String role;
  final bool isActive;
  final String fullName;
  final String specialization;
  final String medicalRegistrationNumber;
  final String medicalCouncilName;
  final String qualificationDegrees;
  final int? yearsOfExperience;
  final String? clinicHospitalAffiliation;
  final String verificationStatus;
  final bool isVerified;
  final DateTime? verifiedAt;
  final String? verificationNotes;
  final String verificationProvider;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DoctorProfileResponse({
    required this.id,
    required this.userId,
    this.phoneNumber,
    this.role = 'doctor',
    this.isActive = true,
    required this.fullName,
    required this.specialization,
    required this.medicalRegistrationNumber,
    required this.medicalCouncilName,
    required this.qualificationDegrees,
    this.yearsOfExperience,
    this.clinicHospitalAffiliation,
    required this.verificationStatus,
    this.isVerified = false,
    this.verifiedAt,
    this.verificationNotes,
    this.verificationProvider = 'manual',
    required this.createdAt,
    required this.updatedAt,
  });

  factory DoctorProfileResponse.fromJson(Map<String, dynamic> json) {
    return DoctorProfileResponse(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      phoneNumber: json['phone_number'] as String?,
      role: json['role'] as String? ?? 'doctor',
      isActive: json['is_active'] as bool? ?? true,
      fullName: json['full_name'] as String? ?? '',
      specialization: json['specialization'] as String? ?? '',
      medicalRegistrationNumber: json['medical_registration_number'] as String? ?? '',
      medicalCouncilName: json['medical_council_name'] as String? ?? '',
      qualificationDegrees: json['qualification_degrees'] as String? ?? '',
      yearsOfExperience: json['years_of_experience'] as int?,
      clinicHospitalAffiliation: json['clinic_hospital_affiliation'] as String?,
      verificationStatus: json['verification_status'] as String? ?? DoctorVerificationStatuses.pending,
      isVerified: json['is_verified'] as bool? ?? false,
      verifiedAt: json['verified_at'] != null ? DateTime.parse(json['verified_at'] as String) : null,
      verificationNotes: json['verification_notes'] as String?,
      verificationProvider: json['verification_provider'] as String? ?? 'manual',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now().toUtc(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : (json['created_at'] != null
              ? DateTime.parse(json['created_at'] as String)
              : DateTime.now().toUtc()),
    );
  }

  bool get isPending => verificationStatus == DoctorVerificationStatuses.pending;
  bool get isSuspended => verificationStatus == DoctorVerificationStatuses.suspended;
  bool get isRejected => verificationStatus == DoctorVerificationStatuses.rejected;
  bool get canEditProfile => verificationStatus != DoctorVerificationStatuses.suspended && isActive;
}

/// Inspection response schema for doctor council verification status.
@immutable
class DoctorVerificationStatusResponse {
  final String doctorId;
  final String userId;
  final String fullName;
  final String medicalRegistrationNumber;
  final String medicalCouncilName;
  final String verificationStatus;
  final bool isVerified;
  final DateTime? verifiedAt;
  final String? verificationNotes;
  final String verificationProvider;
  final DateTime createdAt;

  const DoctorVerificationStatusResponse({
    required this.doctorId,
    required this.userId,
    required this.fullName,
    required this.medicalRegistrationNumber,
    required this.medicalCouncilName,
    required this.verificationStatus,
    this.isVerified = false,
    this.verifiedAt,
    this.verificationNotes,
    this.verificationProvider = 'manual',
    required this.createdAt,
  });

  factory DoctorVerificationStatusResponse.fromJson(Map<String, dynamic> json) {
    return DoctorVerificationStatusResponse(
      doctorId: (json['doctor_id'] ?? json['id']) as String,
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String? ?? '',
      medicalRegistrationNumber: json['medical_registration_number'] as String? ?? '',
      medicalCouncilName: json['medical_council_name'] as String? ?? '',
      verificationStatus: json['verification_status'] as String? ?? DoctorVerificationStatuses.pending,
      isVerified: json['is_verified'] as bool? ?? false,
      verifiedAt: json['verified_at'] != null ? DateTime.parse(json['verified_at'] as String) : null,
      verificationNotes: json['verification_notes'] as String?,
      verificationProvider: json['verification_provider'] as String? ?? 'manual',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isPending => verificationStatus == DoctorVerificationStatuses.pending;
  bool get isSuspended => verificationStatus == DoctorVerificationStatuses.suspended;
  bool get isRejected => verificationStatus == DoctorVerificationStatuses.rejected;
}

/// Payload submitted by authenticated, verified doctor to redeem patient QR token.
@immutable
class DoctorShareRedeemRequest {
  final String qrToken;
  final String? pin;

  const DoctorShareRedeemRequest({
    required this.qrToken,
    this.pin,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'qr_token': qrToken,
    };
    if (pin != null && pin!.trim().isNotEmpty) {
      map['pin'] = pin!.trim();
    }
    return map;
  }
}

/// Response returned upon successful QR token redemption, activating a 24-hr session.
@immutable
class DoctorShareRedeemResponse {
  final String shareId;
  final String patientId;
  final String doctorId;
  final String shareScope;
  final String status;
  final DateTime sessionValidUntil;
  final DateTime redeemedAt;
  final String message;

  const DoctorShareRedeemResponse({
    required this.shareId,
    required this.patientId,
    required this.doctorId,
    required this.shareScope,
    required this.status,
    required this.sessionValidUntil,
    required this.redeemedAt,
    this.message = 'QR share successfully redeemed. Clinic session valid for up to 24 hours.',
  });

  factory DoctorShareRedeemResponse.fromJson(Map<String, dynamic> json) {
    return DoctorShareRedeemResponse(
      shareId: json['share_id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String,
      shareScope: json['share_scope'] as String,
      status: json['status'] as String? ?? 'redeemed',
      sessionValidUntil: DateTime.parse(json['session_valid_until'] as String),
      redeemedAt: DateTime.parse(json['redeemed_at'] as String),
      message: json['message'] as String? ?? 'QR share successfully redeemed.',
    );
  }
}

/// Summary entry for active shared records accessible to the authenticated doctor.
@immutable
class DoctorSharedRecordSummaryResponse {
  final String shareId;
  final String patientId;
  final String shareScope;
  final String status;
  final DateTime sessionValidUntil;
  final DateTime? redeemedAt;
  final DateTime createdAt;

  const DoctorSharedRecordSummaryResponse({
    required this.shareId,
    required this.patientId,
    required this.shareScope,
    required this.status,
    required this.sessionValidUntil,
    this.redeemedAt,
    required this.createdAt,
  });

  factory DoctorSharedRecordSummaryResponse.fromJson(Map<String, dynamic> json) {
    return DoctorSharedRecordSummaryResponse(
      shareId: json['share_id'] as String,
      patientId: json['patient_id'] as String,
      shareScope: json['share_scope'] as String,
      status: json['status'] as String? ?? 'redeemed',
      sessionValidUntil: DateTime.parse(json['session_valid_until'] as String),
      redeemedAt: json['redeemed_at'] != null ? DateTime.parse(json['redeemed_at'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isSessionExpired => DateTime.now().isAfter(sessionValidUntil);

  Duration get remainingSessionTime {
    final diff = sessionValidUntil.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String get formattedSessionTime {
    final r = remainingSessionTime;
    final hours = r.inHours;
    final minutes = r.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }
}

/// Structured clinical records payload returned for an active share grant.
@immutable
class DoctorSharedClinicalRecordsResponse {
  final String shareId;
  final String patientId;
  final String shareScope;
  final DateTime sessionValidUntil;
  final Map<String, dynamic>? patientProfile;
  final List<Map<String, dynamic>>? medicalHistory;
  final List<Map<String, dynamic>>? prescriptions;
  final List<Map<String, dynamic>>? labReports;
  final List<Map<String, dynamic>>? clinicalSummaries;
  final List<Map<String, dynamic>>? documents;

  const DoctorSharedClinicalRecordsResponse({
    required this.shareId,
    required this.patientId,
    required this.shareScope,
    required this.sessionValidUntil,
    this.patientProfile,
    this.medicalHistory,
    this.prescriptions,
    this.labReports,
    this.clinicalSummaries,
    this.documents,
  });

  factory DoctorSharedClinicalRecordsResponse.fromJson(Map<String, dynamic> json) {
    return DoctorSharedClinicalRecordsResponse(
      shareId: json['share_id'] as String,
      patientId: json['patient_id'] as String,
      shareScope: json['share_scope'] as String,
      sessionValidUntil: DateTime.parse(json['session_valid_until'] as String),
      patientProfile: json['patient_profile'] as Map<String, dynamic>?,
      medicalHistory: (json['medical_history'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      prescriptions: (json['prescriptions'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      labReports: (json['lab_reports'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      clinicalSummaries: (json['clinical_summaries'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      documents: (json['documents'] as List<dynamic>?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  bool get isSessionExpired => DateTime.now().isAfter(sessionValidUntil);

  Duration get remainingSessionTime {
    final diff = sessionValidUntil.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }
}
