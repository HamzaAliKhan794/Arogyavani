import 'package:flutter/foundation.dart';

/// Clinical share scopes supported by Arogyavani backend (Milestone 5.7)
class ShareScopes {
  static const String fullSummary = 'full_summary';
  static const String prescriptionsOnly = 'prescriptions_only';
  static const String labReportsOnly = 'lab_reports_only';
  static const String specificConsultation = 'specific_consultation';

  static const List<String> all = [
    fullSummary,
    prescriptionsOnly,
    labReportsOnly,
    specificConsultation,
  ];

  static String toDisplayLabel(String scope) {
    switch (scope) {
      case fullSummary:
        return 'Full Medical Summary';
      case prescriptionsOnly:
        return 'Prescriptions Only';
      case labReportsOnly:
        return 'Lab Reports Only';
      case specificConsultation:
        return 'Specific Consultation';
      default:
        return scope;
    }
  }
}

/// Clinical consent purposes recognized under DPDP framework
class ConsentPurposes {
  static const String consultation = 'consultation';
  static const String secondOpinion = 'second_opinion';
  static const String emergencyCare = 'emergency_care';
  static const String careContinuity = 'care_continuity';

  static const List<String> all = [
    consultation,
    secondOpinion,
    emergencyCare,
    careContinuity,
  ];

  static String toDisplayLabel(String purpose) {
    switch (purpose) {
      case consultation:
        return 'Standard Consultation';
      case secondOpinion:
        return 'Second Medical Opinion';
      case emergencyCare:
        return 'Emergency Care';
      case careContinuity:
        return 'Care Continuity';
      default:
        return purpose;
    }
  }
}

/// Share lifecycle statuses
class ShareStatuses {
  static const String active = 'active';
  static const String redeemed = 'redeemed';
  static const String expired = 'expired';
  static const String revoked = 'revoked';
}

/// Payload submitted by authenticated patient to initiate QR record sharing.
@immutable
class PatientShareCreateRequest {
  final String doctorId;
  final String shareScope;
  final List<String> allowedCategories;
  final String? targetConsultationId;
  final String purposeOfAccess;
  final String? pin;

  const PatientShareCreateRequest({
    required this.doctorId,
    this.shareScope = ShareScopes.fullSummary,
    this.allowedCategories = const ['all'],
    this.targetConsultationId,
    this.purposeOfAccess = ConsentPurposes.consultation,
    this.pin,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'doctor_id': doctorId,
      'share_scope': shareScope,
      'allowed_categories': allowedCategories,
      'purpose_of_access': purposeOfAccess,
    };
    if (targetConsultationId != null && targetConsultationId!.isNotEmpty) {
      map['target_consultation_id'] = targetConsultationId;
    }
    if (pin != null && pin!.isNotEmpty) {
      map['pin'] = pin;
    }
    return map;
  }
}

/// Response returned once to patient upon share creation, containing raw ephemeral qr_token.
@immutable
class PatientShareCreateResponse {
  final String id;
  final String patientId;
  final String? doctorId;
  final String shareScope;
  final List<String> allowedCategories;
  final String status;
  final DateTime expiresAt;
  final String qrToken;
  final bool hasPin;
  final DateTime createdAt;

  const PatientShareCreateResponse({
    required this.id,
    required this.patientId,
    this.doctorId,
    required this.shareScope,
    required this.allowedCategories,
    required this.status,
    required this.expiresAt,
    required this.qrToken,
    required this.hasPin,
    required this.createdAt,
  });

  factory PatientShareCreateResponse.fromJson(Map<String, dynamic> json) {
    return PatientShareCreateResponse(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String?,
      shareScope: json['share_scope'] as String? ?? ShareScopes.fullSummary,
      allowedCategories: (json['allowed_categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['all'],
      status: json['status'] as String? ?? ShareStatuses.active,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      qrToken: json['qr_token'] as String,
      hasPin: json['has_pin'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt) || status == ShareStatuses.expired || status == ShareStatuses.revoked;

  Duration get remainingTime {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String get formattedRemainingTime {
    final r = remainingTime;
    final m = r.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = r.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  PatientShareSummaryResponse toSummary() {
    return PatientShareSummaryResponse(
      id: id,
      patientId: patientId,
      doctorId: doctorId,
      shareScope: shareScope,
      status: status,
      expiresAt: expiresAt,
      hasPin: hasPin,
      createdAt: createdAt,
    );
  }
}

/// Summary of a patient's sharing request without tokens or hashes.
@immutable
class PatientShareSummaryResponse {
  final String id;
  final String patientId;
  final String? doctorId;
  final String shareScope;
  final String status;
  final DateTime expiresAt;
  final DateTime? sessionValidUntil;
  final DateTime? redeemedAt;
  final DateTime? revokedAt;
  final bool hasPin;
  final DateTime createdAt;

  const PatientShareSummaryResponse({
    required this.id,
    required this.patientId,
    this.doctorId,
    required this.shareScope,
    required this.status,
    required this.expiresAt,
    this.sessionValidUntil,
    this.redeemedAt,
    this.revokedAt,
    required this.hasPin,
    required this.createdAt,
  });

  factory PatientShareSummaryResponse.fromJson(Map<String, dynamic> json) {
    return PatientShareSummaryResponse(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String?,
      shareScope: json['share_scope'] as String? ?? ShareScopes.fullSummary,
      status: json['status'] as String? ?? ShareStatuses.active,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      sessionValidUntil: json['session_valid_until'] != null
          ? DateTime.parse(json['session_valid_until'] as String)
          : null,
      redeemedAt: json['redeemed_at'] != null
          ? DateTime.parse(json['redeemed_at'] as String)
          : null,
      revokedAt: json['revoked_at'] != null
          ? DateTime.parse(json['revoked_at'] as String)
          : null,
      hasPin: json['has_pin'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isActive => status == ShareStatuses.active && !isExpired;
  bool get isRedeemed => status == ShareStatuses.redeemed;
  bool get isRevoked => status == ShareStatuses.revoked;
  bool get isExpired => DateTime.now().isAfter(expiresAt) || status == ShareStatuses.expired;

  Duration get remainingTime {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String get formattedRemainingTime {
    final r = remainingTime;
    final m = r.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = r.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  PatientShareSummaryResponse copyWith({
    String? status,
    DateTime? revokedAt,
  }) {
    return PatientShareSummaryResponse(
      id: id,
      patientId: patientId,
      doctorId: doctorId,
      shareScope: shareScope,
      status: status ?? this.status,
      expiresAt: expiresAt,
      sessionValidUntil: sessionValidUntil,
      redeemedAt: redeemedAt,
      revokedAt: revokedAt ?? this.revokedAt,
      hasPin: hasPin,
      createdAt: createdAt,
    );
  }
}

/// Detailed view of a patient's sharing request.
@immutable
class PatientShareDetailResponse {
  final String id;
  final String patientId;
  final String? doctorId;
  final String shareScope;
  final String status;
  final DateTime expiresAt;
  final DateTime? sessionValidUntil;
  final DateTime? redeemedAt;
  final DateTime? revokedAt;
  final bool hasPin;
  final DateTime createdAt;
  final List<String>? allowedCategories;
  final String? targetConsultationId;

  const PatientShareDetailResponse({
    required this.id,
    required this.patientId,
    this.doctorId,
    required this.shareScope,
    required this.status,
    required this.expiresAt,
    this.sessionValidUntil,
    this.redeemedAt,
    this.revokedAt,
    required this.hasPin,
    required this.createdAt,
    this.allowedCategories,
    this.targetConsultationId,
  });

  factory PatientShareDetailResponse.fromJson(Map<String, dynamic> json) {
    return PatientShareDetailResponse(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String?,
      shareScope: json['share_scope'] as String? ?? ShareScopes.fullSummary,
      status: json['status'] as String? ?? ShareStatuses.active,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      sessionValidUntil: json['session_valid_until'] != null
          ? DateTime.parse(json['session_valid_until'] as String)
          : null,
      redeemedAt: json['redeemed_at'] != null
          ? DateTime.parse(json['redeemed_at'] as String)
          : null,
      revokedAt: json['revoked_at'] != null
          ? DateTime.parse(json['revoked_at'] as String)
          : null,
      hasPin: json['has_pin'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      allowedCategories: (json['allowed_categories'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      targetConsultationId: json['target_consultation_id'] as String?,
    );
  }

  bool get isActive => status == ShareStatuses.active && !isExpired;
  bool get isRedeemed => status == ShareStatuses.redeemed;
  bool get isRevoked => status == ShareStatuses.revoked;
  bool get isExpired => DateTime.now().isAfter(expiresAt) || status == ShareStatuses.expired;
}

/// Response returned upon immediate revocation of a share grant.
@immutable
class PatientShareRevokeResponse {
  final String shareId;
  final String status;
  final DateTime revokedAt;
  final String message;

  const PatientShareRevokeResponse({
    required this.shareId,
    required this.status,
    required this.revokedAt,
    required this.message,
  });

  factory PatientShareRevokeResponse.fromJson(Map<String, dynamic> json) {
    return PatientShareRevokeResponse(
      shareId: (json['share_id'] ?? json['id']) as String,
      status: json['status'] as String? ?? ShareStatuses.revoked,
      revokedAt: DateTime.parse(json['revoked_at'] as String),
      message: json['message'] as String? ??
          'Share grant and associated access sessions successfully revoked.',
    );
  }
}
