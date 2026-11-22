import 'package:flutter/foundation.dart';

/// Categories supported by the backend medical history module.
class MedicalHistoryCategories {
  MedicalHistoryCategories._();

  static const String chronicCondition = 'chronic_condition';
  static const String currentMedication = 'current_medication';
  static const String allergy = 'allergy';
  static const String pastSurgery = 'past_surgery';
  static const String familyHistory = 'family_history';
  static const String lifestyle = 'lifestyle';

  static const List<String> all = [
    chronicCondition,
    currentMedication,
    allergy,
    pastSurgery,
    familyHistory,
    lifestyle,
  ];

  static String getDisplayName(String category) {
    switch (category) {
      case chronicCondition:
        return 'Chronic Condition';
      case currentMedication:
        return 'Current Medication';
      case allergy:
        return 'Allergy';
      case pastSurgery:
        return 'Past Surgery';
      case familyHistory:
        return 'Family History';
      case lifestyle:
        return 'Lifestyle & Habits';
      default:
        return category;
    }
  }
}

/// Severities supported by the backend medical history module.
class MedicalHistorySeverities {
  MedicalHistorySeverities._();

  static const String mild = 'mild';
  static const String moderate = 'moderate';
  static const String severe = 'severe';
  static const String lifeThreatening = 'life_threatening';

  static const List<String> all = [
    mild,
    moderate,
    severe,
    lifeThreatening,
  ];

  static String getDisplayName(String? severity) {
    switch (severity) {
      case mild:
        return 'Mild';
      case moderate:
        return 'Moderate';
      case severe:
        return 'Severe';
      case lifeThreatening:
        return 'Life Threatening';
      default:
        return severity ?? 'Unspecified';
    }
  }
}

/// Typed model matching the FastAPI `MedicalHistoryResponse` schema.
@immutable
class MedicalHistoryModel {
  final String id;
  final String patientId;
  final String category;
  final String title;
  final String? description;
  final String? severity;
  final DateTime? onsetDate;
  final bool isActive;
  final String? source;
  final String? reviewStatus;
  final String? reviewedByDoctorId;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MedicalHistoryModel({
    required this.id,
    required this.patientId,
    required this.category,
    required this.title,
    this.description,
    this.severity,
    this.onsetDate,
    this.isActive = true,
    this.source = 'patient_reported',
    this.reviewStatus = 'unreviewed',
    this.reviewedByDoctorId,
    this.metadata = const {},
    this.createdAt,
    this.updatedAt,
  });

  factory MedicalHistoryModel.fromJson(Map<String, dynamic> json) {
    DateTime? parsedOnset;
    if (json['onset_date'] != null) {
      try {
        parsedOnset = DateTime.parse(json['onset_date'].toString());
      } catch (_) {}
    }

    DateTime? parsedCreated;
    if (json['created_at'] != null) {
      try {
        parsedCreated = DateTime.parse(json['created_at'].toString());
      } catch (_) {}
    }

    DateTime? parsedUpdated;
    if (json['updated_at'] != null) {
      try {
        parsedUpdated = DateTime.parse(json['updated_at'].toString());
      } catch (_) {}
    }

    Map<String, dynamic> parsedMeta = {};
    if (json['metadata'] is Map<String, dynamic>) {
      parsedMeta = json['metadata'] as Map<String, dynamic>;
    } else if (json['metadata_'] is Map<String, dynamic>) {
      parsedMeta = json['metadata_'] as Map<String, dynamic>;
    }

    return MedicalHistoryModel(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      category: json['category']?.toString() ?? MedicalHistoryCategories.chronicCondition,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      severity: json['severity']?.toString(),
      onsetDate: parsedOnset,
      isActive: json['is_active'] != false,
      source: json['source']?.toString(),
      reviewStatus: json['review_status']?.toString(),
      reviewedByDoctorId: json['reviewed_by_doctor_id']?.toString(),
      metadata: parsedMeta,
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'category': category,
      'title': title,
      if (description != null) 'description': description,
      if (severity != null) 'severity': severity,
      if (onsetDate != null)
        'onset_date':
            '${onsetDate!.year.toString().padLeft(4, '0')}-${onsetDate!.month.toString().padLeft(2, '0')}-${onsetDate!.day.toString().padLeft(2, '0')}',
      'is_active': isActive,
      if (source != null) 'source': source,
      if (reviewStatus != null) 'review_status': reviewStatus,
      if (reviewedByDoctorId != null) 'reviewed_by_doctor_id': reviewedByDoctorId,
      'metadata': metadata,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}

/// Schema for creating or fully replacing a patient medical history record (PUT).
@immutable
class MedicalHistoryCreateUpdate {
  final String category;
  final String title;
  final String? description;
  final String? severity;
  final DateTime? onsetDate;
  final bool isActive;
  final Map<String, dynamic> metadata;

  const MedicalHistoryCreateUpdate({
    required this.category,
    required this.title,
    this.description,
    this.severity,
    this.onsetDate,
    this.isActive = true,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'title': title,
      if (description != null) 'description': description,
      if (severity != null) 'severity': severity,
      if (onsetDate != null)
        'onset_date':
            '${onsetDate!.year.toString().padLeft(4, '0')}-${onsetDate!.month.toString().padLeft(2, '0')}-${onsetDate!.day.toString().padLeft(2, '0')}',
      'is_active': isActive,
      'metadata': metadata,
    };
  }
}

/// Schema for partially updating an existing medical history record (PATCH).
@immutable
class MedicalHistoryPatch {
  final String? category;
  final String? title;
  final String? description;
  final String? severity;
  final DateTime? onsetDate;
  final bool? isActive;
  final Map<String, dynamic>? metadata;

  const MedicalHistoryPatch({
    this.category,
    this.title,
    this.description,
    this.severity,
    this.onsetDate,
    this.isActive,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (category != null) map['category'] = category;
    if (title != null) map['title'] = title;
    if (description != null) map['description'] = description;
    if (severity != null) map['severity'] = severity;
    if (onsetDate != null) {
      map['onset_date'] =
          '${onsetDate!.year.toString().padLeft(4, '0')}-${onsetDate!.month.toString().padLeft(2, '0')}-${onsetDate!.day.toString().padLeft(2, '0')}';
    }
    if (isActive != null) map['is_active'] = isActive;
    if (metadata != null) map['metadata'] = metadata;
    return map;
  }
}
