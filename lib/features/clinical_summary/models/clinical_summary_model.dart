import 'package:flutter/foundation.dart';

/// Clinical summary state enum constants conforming to backend CheckConstraint.
class SummaryStates {
  SummaryStates._();

  static const String aiDraft = 'ai_draft';
  static const String doctorReviewed = 'doctor_reviewed';
  static const String finalized = 'finalized';
  static const String superseded = 'superseded';
}

/// Clinical summary type enum constants conforming to backend CheckConstraint.
class SummaryTypes {
  SummaryTypes._();

  static const String soapNote = 'soap_note';
  static const String symptomTimeline = 'symptom_timeline';
  static const String patientLaymanSummary = 'patient_layman_summary';
  static const String dischargeSummary = 'discharge_summary';
}

/// Request parameters for generating a patient clinical summary.
@immutable
class ClinicalSummaryGenerateRequest {
  final String? consultationId;
  final String? voiceRecordingId;

  const ClinicalSummaryGenerateRequest({
    this.consultationId,
    this.voiceRecordingId,
  });

  Map<String, dynamic> toJson() {
    return {
      if (consultationId != null && consultationId!.trim().isNotEmpty)
        'consultation_id': consultationId!.trim(),
      if (voiceRecordingId != null && voiceRecordingId!.trim().isNotEmpty)
        'voice_recording_id': voiceRecordingId!.trim(),
    };
  }
}

/// Request parameters for amending/editing a draft clinical summary.
/// Creates a new revision linked to the previous summary to preserve provenance.
@immutable
class ClinicalSummaryUpdate {
  final String? chiefComplaint;
  final String? historyOfPresentIllness;
  final String? subjective;
  final String? objective;
  final String? assessment;
  final String? plan;
  final List<Map<String, dynamic>>? structuredSymptoms;

  const ClinicalSummaryUpdate({
    this.chiefComplaint,
    this.historyOfPresentIllness,
    this.subjective,
    this.objective,
    this.assessment,
    this.plan,
    this.structuredSymptoms,
  });

  Map<String, dynamic> toJson() {
    return {
      if (chiefComplaint != null) 'chief_complaint': chiefComplaint,
      if (historyOfPresentIllness != null)
        'history_of_present_illness': historyOfPresentIllness,
      if (subjective != null) 'subjective': subjective,
      if (objective != null) 'objective': objective,
      if (assessment != null) 'assessment': assessment,
      if (plan != null) 'plan': plan,
      if (structuredSymptoms != null) 'structured_symptoms': structuredSymptoms,
    };
  }
}

/// Full structured representation of a patient clinical summary returned by FastAPI.
@immutable
class ClinicalSummaryResponse {
  final String id;
  final String patientId;
  final String? consultationId;
  final String? voiceRecordingId;
  final String? parentSummaryId;
  final String summaryType;
  final String summaryState;
  final String? chiefComplaint;
  final String? historyOfPresentIllness;
  final String? subjective;
  final String? objective;
  final String? assessment;
  final String? plan;
  final List<dynamic> structuredSymptoms;
  final List<dynamic> suggestedDiagnoses;
  final List<dynamic> flaggedRedFlags;
  final String aiModelName;
  final String aiModelVersion;
  final String promptTemplateVersion;
  final bool isMock;
  final bool isReviewedByDoctor;
  final DateTime? doctorReviewedAt;
  final String? doctorAmendments;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClinicalSummaryResponse({
    required this.id,
    required this.patientId,
    this.consultationId,
    this.voiceRecordingId,
    this.parentSummaryId,
    required this.summaryType,
    required this.summaryState,
    this.chiefComplaint,
    this.historyOfPresentIllness,
    this.subjective,
    this.objective,
    this.assessment,
    this.plan,
    this.structuredSymptoms = const [],
    this.suggestedDiagnoses = const [],
    this.flaggedRedFlags = const [],
    required this.aiModelName,
    required this.aiModelVersion,
    required this.promptTemplateVersion,
    this.isMock = false,
    this.isReviewedByDoctor = false,
    this.doctorReviewedAt,
    this.doctorAmendments,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClinicalSummaryResponse.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now();
      return DateTime.tryParse(val.toString()) ?? DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      return DateTime.tryParse(val.toString());
    }

    final modelName = json['ai_model_name']?.toString() ?? 'unknown';
    final isMockComputed = json['is_mock'] == true ||
        modelName.toLowerCase().startsWith('mock');

    return ClinicalSummaryResponse(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      consultationId: json['consultation_id']?.toString(),
      voiceRecordingId: json['voice_recording_id']?.toString(),
      parentSummaryId: json['parent_summary_id']?.toString(),
      summaryType: json['summary_type']?.toString() ?? SummaryTypes.patientLaymanSummary,
      summaryState: json['summary_state']?.toString() ?? SummaryStates.aiDraft,
      chiefComplaint: json['chief_complaint']?.toString(),
      historyOfPresentIllness: json['history_of_present_illness']?.toString(),
      subjective: json['subjective']?.toString(),
      objective: json['objective']?.toString(),
      assessment: json['assessment']?.toString(),
      plan: json['plan']?.toString(),
      structuredSymptoms: json['structured_symptoms'] is List
          ? List<dynamic>.from(json['structured_symptoms'] as List)
          : const [],
      suggestedDiagnoses: json['suggested_diagnoses'] is List
          ? List<dynamic>.from(json['suggested_diagnoses'] as List)
          : const [],
      flaggedRedFlags: json['flagged_red_flags'] is List
          ? List<dynamic>.from(json['flagged_red_flags'] as List)
          : const [],
      aiModelName: modelName,
      aiModelVersion: json['ai_model_version']?.toString() ?? '1.0',
      promptTemplateVersion: json['prompt_template_version']?.toString() ?? 'v1.0',
      isMock: isMockComputed,
      isReviewedByDoctor: json['is_reviewed_by_doctor'] == true,
      doctorReviewedAt: parseNullableDate(json['doctor_reviewed_at']),
      doctorAmendments: json['doctor_amendments']?.toString(),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      if (consultationId != null) 'consultation_id': consultationId,
      if (voiceRecordingId != null) 'voice_recording_id': voiceRecordingId,
      if (parentSummaryId != null) 'parent_summary_id': parentSummaryId,
      'summary_type': summaryType,
      'summary_state': summaryState,
      if (chiefComplaint != null) 'chief_complaint': chiefComplaint,
      if (historyOfPresentIllness != null)
        'history_of_present_illness': historyOfPresentIllness,
      if (subjective != null) 'subjective': subjective,
      if (objective != null) 'objective': objective,
      if (assessment != null) 'assessment': assessment,
      if (plan != null) 'plan': plan,
      'structured_symptoms': structuredSymptoms,
      'suggested_diagnoses': suggestedDiagnoses,
      'flagged_red_flags': flaggedRedFlags,
      'ai_model_name': aiModelName,
      'ai_model_version': aiModelVersion,
      'prompt_template_version': promptTemplateVersion,
      'is_mock': isMock,
      'is_reviewed_by_doctor': isReviewedByDoctor,
      if (doctorReviewedAt != null)
        'doctor_reviewed_at': doctorReviewedAt!.toIso8601String(),
      if (doctorAmendments != null) 'doctor_amendments': doctorAmendments,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ClinicalSummaryResponse copyWith({
    String? id,
    String? patientId,
    String? consultationId,
    String? voiceRecordingId,
    String? parentSummaryId,
    String? summaryType,
    String? summaryState,
    String? chiefComplaint,
    String? historyOfPresentIllness,
    String? subjective,
    String? objective,
    String? assessment,
    String? plan,
    List<dynamic>? structuredSymptoms,
    List<dynamic>? suggestedDiagnoses,
    List<dynamic>? flaggedRedFlags,
    String? aiModelName,
    String? aiModelVersion,
    String? promptTemplateVersion,
    bool? isMock,
    bool? isReviewedByDoctor,
    DateTime? doctorReviewedAt,
    String? doctorAmendments,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClinicalSummaryResponse(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      consultationId: consultationId ?? this.consultationId,
      voiceRecordingId: voiceRecordingId ?? this.voiceRecordingId,
      parentSummaryId: parentSummaryId ?? this.parentSummaryId,
      summaryType: summaryType ?? this.summaryType,
      summaryState: summaryState ?? this.summaryState,
      chiefComplaint: chiefComplaint ?? this.chiefComplaint,
      historyOfPresentIllness:
          historyOfPresentIllness ?? this.historyOfPresentIllness,
      subjective: subjective ?? this.subjective,
      objective: objective ?? this.objective,
      assessment: assessment ?? this.assessment,
      plan: plan ?? this.plan,
      structuredSymptoms: structuredSymptoms ?? this.structuredSymptoms,
      suggestedDiagnoses: suggestedDiagnoses ?? this.suggestedDiagnoses,
      flaggedRedFlags: flaggedRedFlags ?? this.flaggedRedFlags,
      aiModelName: aiModelName ?? this.aiModelName,
      aiModelVersion: aiModelVersion ?? this.aiModelVersion,
      promptTemplateVersion:
          promptTemplateVersion ?? this.promptTemplateVersion,
      isMock: isMock ?? this.isMock,
      isReviewedByDoctor: isReviewedByDoctor ?? this.isReviewedByDoctor,
      doctorReviewedAt: doctorReviewedAt ?? this.doctorReviewedAt,
      doctorAmendments: doctorAmendments ?? this.doctorAmendments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // State lifecycle helpers
  bool get isDraft => summaryState == SummaryStates.aiDraft;
  bool get isFinalized => summaryState == SummaryStates.finalized;
  bool get isSuperseded => summaryState == SummaryStates.superseded;
  bool get isDoctorReviewed => summaryState == SummaryStates.doctorReviewed;

  bool get canEdit => !isFinalized && !isSuperseded;
  bool get canConfirm => !isFinalized && !isSuperseded;

  /// Human-friendly display badge for current state.
  String get displayStateLabel {
    switch (summaryState) {
      case SummaryStates.finalized:
        return 'Confirmed by Patient';
      case SummaryStates.doctorReviewed:
        return 'Doctor Reviewed';
      case SummaryStates.superseded:
        return 'Superseded Revision';
      case SummaryStates.aiDraft:
      default:
        return 'AI-Generated Draft';
    }
  }
}

/// Paginated list of clinical summaries.
@immutable
class ClinicalSummaryListResponse {
  final List<ClinicalSummaryResponse> items;
  final int total;
  final int skip;
  final int limit;

  const ClinicalSummaryListResponse({
    required this.items,
    required this.total,
    this.skip = 0,
    this.limit = 50,
  });

  factory ClinicalSummaryListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return ClinicalSummaryListResponse(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ClinicalSummaryResponse.fromJson)
          .toList(),
      total: json['total'] is int
          ? json['total'] as int
          : int.tryParse(json['total']?.toString() ?? '0') ?? 0,
      skip: json['skip'] is int
          ? json['skip'] as int
          : int.tryParse(json['skip']?.toString() ?? '0') ?? 0,
      limit: json['limit'] is int
          ? json['limit'] as int
          : int.tryParse(json['limit']?.toString() ?? '50') ?? 50,
    );
  }
}

/// Response returned when a patient explicitly confirms a summary.
@immutable
class ClinicalSummaryConfirmResponse {
  final String message;
  final String summaryId;
  final String summaryState;
  final DateTime confirmedAt;

  const ClinicalSummaryConfirmResponse({
    required this.message,
    required this.summaryId,
    required this.summaryState,
    required this.confirmedAt,
  });

  factory ClinicalSummaryConfirmResponse.fromJson(Map<String, dynamic> json) {
    return ClinicalSummaryConfirmResponse(
      message: json['message']?.toString() ?? 'Clinical summary confirmed successfully',
      summaryId: json['summary_id']?.toString() ?? '',
      summaryState: json['summary_state']?.toString() ?? SummaryStates.finalized,
      confirmedAt: DateTime.tryParse(json['confirmed_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
