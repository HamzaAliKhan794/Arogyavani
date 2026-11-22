import 'package:flutter/foundation.dart';

/// Clinical extraction execution and review statuses.
class ExtractionStatuses {
  ExtractionStatuses._();

  static const String pending = 'pending';
  static const String processing = 'processing';
  static const String completed = 'completed';
  static const String failed = 'failed';
}

class ReviewStatuses {
  ReviewStatuses._();

  static const String unreviewed = 'unreviewed';
  static const String patientEdited = 'patient_edited';
  static const String patientConfirmed = 'patient_confirmed';
}

/// Extracted symptom entry.
@immutable
class SymptomEntry {
  final String symptom;
  final String? onset;
  final String? duration;
  final String? frequency;
  final String? severity;
  final String? notes;

  const SymptomEntry({
    required this.symptom,
    this.onset,
    this.duration,
    this.frequency,
    this.severity,
    this.notes,
  });

  factory SymptomEntry.fromJson(Map<String, dynamic> json) {
    return SymptomEntry(
      symptom: json['symptom']?.toString() ?? '',
      onset: json['onset']?.toString(),
      duration: json['duration']?.toString(),
      frequency: json['frequency']?.toString(),
      severity: json['severity']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symptom': symptom,
      if (onset != null) 'onset': onset,
      if (duration != null) 'duration': duration,
      if (frequency != null) 'frequency': frequency,
      if (severity != null) 'severity': severity,
      if (notes != null) 'notes': notes,
    };
  }

  SymptomEntry copyWith({
    String? symptom,
    String? onset,
    String? duration,
    String? frequency,
    String? severity,
    String? notes,
  }) {
    return SymptomEntry(
      symptom: symptom ?? this.symptom,
      onset: onset ?? this.onset,
      duration: duration ?? this.duration,
      frequency: frequency ?? this.frequency,
      severity: severity ?? this.severity,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SymptomEntry &&
          runtimeType == other.runtimeType &&
          symptom == other.symptom &&
          onset == other.onset &&
          duration == other.duration &&
          frequency == other.frequency &&
          severity == other.severity &&
          notes == other.notes;

  @override
  int get hashCode => Object.hash(symptom, onset, duration, frequency, severity, notes);
}

/// Extracted past condition entry.
@immutable
class PastConditionEntry {
  final String condition;
  final String? onsetOrYear;
  final String? notes;

  const PastConditionEntry({
    required this.condition,
    this.onsetOrYear,
    this.notes,
  });

  factory PastConditionEntry.fromJson(Map<String, dynamic> json) {
    return PastConditionEntry(
      condition: json['condition']?.toString() ?? '',
      onsetOrYear: json['onset_or_year']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'condition': condition,
      if (onsetOrYear != null) 'onset_or_year': onsetOrYear,
      if (notes != null) 'notes': notes,
    };
  }

  PastConditionEntry copyWith({
    String? condition,
    String? onsetOrYear,
    String? notes,
  }) {
    return PastConditionEntry(
      condition: condition ?? this.condition,
      onsetOrYear: onsetOrYear ?? this.onsetOrYear,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PastConditionEntry &&
          runtimeType == other.runtimeType &&
          condition == other.condition &&
          onsetOrYear == other.onsetOrYear &&
          notes == other.notes;

  @override
  int get hashCode => Object.hash(condition, onsetOrYear, notes);
}

/// Extracted medication entry.
@immutable
class MedicationEntry {
  final String medicationName;
  final String? dosage;
  final String? frequency;
  final String? purpose;

  const MedicationEntry({
    required this.medicationName,
    this.dosage,
    this.frequency,
    this.purpose,
  });

  factory MedicationEntry.fromJson(Map<String, dynamic> json) {
    return MedicationEntry(
      medicationName: json['medication_name']?.toString() ?? '',
      dosage: json['dosage']?.toString(),
      frequency: json['frequency']?.toString(),
      purpose: json['purpose']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'medication_name': medicationName,
      if (dosage != null) 'dosage': dosage,
      if (frequency != null) 'frequency': frequency,
      if (purpose != null) 'purpose': purpose,
    };
  }

  MedicationEntry copyWith({
    String? medicationName,
    String? dosage,
    String? frequency,
    String? purpose,
  }) {
    return MedicationEntry(
      medicationName: medicationName ?? this.medicationName,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      purpose: purpose ?? this.purpose,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicationEntry &&
          runtimeType == other.runtimeType &&
          medicationName == other.medicationName &&
          dosage == other.dosage &&
          frequency == other.frequency &&
          purpose == other.purpose;

  @override
  int get hashCode => Object.hash(medicationName, dosage, frequency, purpose);
}

/// Extracted allergy entry.
@immutable
class AllergyEntry {
  final String allergen;
  final String? reaction;
  final String? severity;

  const AllergyEntry({
    required this.allergen,
    this.reaction,
    this.severity,
  });

  factory AllergyEntry.fromJson(Map<String, dynamic> json) {
    return AllergyEntry(
      allergen: json['allergen']?.toString() ?? '',
      reaction: json['reaction']?.toString(),
      severity: json['severity']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'allergen': allergen,
      if (reaction != null) 'reaction': reaction,
      if (severity != null) 'severity': severity,
    };
  }

  AllergyEntry copyWith({
    String? allergen,
    String? reaction,
    String? severity,
  }) {
    return AllergyEntry(
      allergen: allergen ?? this.allergen,
      reaction: reaction ?? this.reaction,
      severity: severity ?? this.severity,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AllergyEntry &&
          runtimeType == other.runtimeType &&
          allergen == other.allergen &&
          reaction == other.reaction &&
          severity == other.severity;

  @override
  int get hashCode => Object.hash(allergen, reaction, severity);
}

/// Extracted surgery entry.
@immutable
class SurgeryEntry {
  final String procedure;
  final String? approximateDate;
  final String? notes;

  const SurgeryEntry({
    required this.procedure,
    this.approximateDate,
    this.notes,
  });

  factory SurgeryEntry.fromJson(Map<String, dynamic> json) {
    return SurgeryEntry(
      procedure: json['procedure']?.toString() ?? '',
      approximateDate: json['approximate_date']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'procedure': procedure,
      if (approximateDate != null) 'approximate_date': approximateDate,
      if (notes != null) 'notes': notes,
    };
  }

  SurgeryEntry copyWith({
    String? procedure,
    String? approximateDate,
    String? notes,
  }) {
    return SurgeryEntry(
      procedure: procedure ?? this.procedure,
      approximateDate: approximateDate ?? this.approximateDate,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SurgeryEntry &&
          runtimeType == other.runtimeType &&
          procedure == other.procedure &&
          approximateDate == other.approximateDate &&
          notes == other.notes;

  @override
  int get hashCode => Object.hash(procedure, approximateDate, notes);
}

/// Extracted family history entry.
@immutable
class FamilyHistoryEntry {
  final String relation;
  final String condition;
  final String? notes;

  const FamilyHistoryEntry({
    required this.relation,
    required this.condition,
    this.notes,
  });

  factory FamilyHistoryEntry.fromJson(Map<String, dynamic> json) {
    return FamilyHistoryEntry(
      relation: json['relation']?.toString() ?? '',
      condition: json['condition']?.toString() ?? '',
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'relation': relation,
      'condition': condition,
      if (notes != null) 'notes': notes,
    };
  }

  FamilyHistoryEntry copyWith({
    String? relation,
    String? condition,
    String? notes,
  }) {
    return FamilyHistoryEntry(
      relation: relation ?? this.relation,
      condition: condition ?? this.condition,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyHistoryEntry &&
          runtimeType == other.runtimeType &&
          relation == other.relation &&
          condition == other.condition &&
          notes == other.notes;

  @override
  int get hashCode => Object.hash(relation, condition, notes);
}

/// Extracted lifestyle entry.
@immutable
class LifestyleEntry {
  final String category;
  final String description;

  const LifestyleEntry({
    required this.category,
    required this.description,
  });

  factory LifestyleEntry.fromJson(Map<String, dynamic> json) {
    return LifestyleEntry(
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'description': description,
    };
  }

  LifestyleEntry copyWith({
    String? category,
    String? description,
  }) {
    return LifestyleEntry(
      category: category ?? this.category,
      description: description ?? this.description,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LifestyleEntry &&
          runtimeType == other.runtimeType &&
          category == other.category &&
          description == other.description;

  @override
  int get hashCode => Object.hash(category, description);
}

/// Comprehensive structured clinical data extracted by AI.
@immutable
class ExtractedClinicalData {
  final String? chiefComplaint;
  final List<SymptomEntry> symptoms;
  final List<PastConditionEntry> pastMedicalHistory;
  final List<MedicationEntry> currentMedications;
  final List<AllergyEntry> knownAllergies;
  final List<SurgeryEntry> previousSurgeries;
  final List<FamilyHistoryEntry> familyMedicalHistory;
  final List<LifestyleEntry> relevantLifestyle;
  final List<String> uncertaintiesOrContradictions;
  final String? additionalNotes;

  const ExtractedClinicalData({
    this.chiefComplaint,
    this.symptoms = const [],
    this.pastMedicalHistory = const [],
    this.currentMedications = const [],
    this.knownAllergies = const [],
    this.previousSurgeries = const [],
    this.familyMedicalHistory = const [],
    this.relevantLifestyle = const [],
    this.uncertaintiesOrContradictions = const [],
    this.additionalNotes,
  });

  /// Factory creating an empty clinical data structure.
  factory ExtractedClinicalData.empty() => const ExtractedClinicalData();

  factory ExtractedClinicalData.fromJson(Map<String, dynamic> json) {
    return ExtractedClinicalData(
      chiefComplaint: json['chief_complaint']?.toString(),
      symptoms: (json['symptoms'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(SymptomEntry.fromJson)
              .toList() ??
          const [],
      pastMedicalHistory: (json['past_medical_history'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(PastConditionEntry.fromJson)
              .toList() ??
          const [],
      currentMedications: (json['current_medications'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(MedicationEntry.fromJson)
              .toList() ??
          const [],
      knownAllergies: (json['known_allergies'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(AllergyEntry.fromJson)
              .toList() ??
          const [],
      previousSurgeries: (json['previous_surgeries'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(SurgeryEntry.fromJson)
              .toList() ??
          const [],
      familyMedicalHistory: (json['family_medical_history'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(FamilyHistoryEntry.fromJson)
              .toList() ??
          const [],
      relevantLifestyle: (json['relevant_lifestyle'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .map(LifestyleEntry.fromJson)
              .toList() ??
          const [],
      uncertaintiesOrContradictions: (json['uncertainties_or_contradictions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      additionalNotes: json['additional_notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (chiefComplaint != null) 'chief_complaint': chiefComplaint,
      'symptoms': symptoms.map((e) => e.toJson()).toList(),
      'past_medical_history': pastMedicalHistory.map((e) => e.toJson()).toList(),
      'current_medications': currentMedications.map((e) => e.toJson()).toList(),
      'known_allergies': knownAllergies.map((e) => e.toJson()).toList(),
      'previous_surgeries': previousSurgeries.map((e) => e.toJson()).toList(),
      'family_medical_history': familyMedicalHistory.map((e) => e.toJson()).toList(),
      'relevant_lifestyle': relevantLifestyle.map((e) => e.toJson()).toList(),
      'uncertainties_or_contradictions': uncertaintiesOrContradictions,
      if (additionalNotes != null) 'additional_notes': additionalNotes,
    };
  }

  ExtractedClinicalData copyWith({
    String? chiefComplaint,
    List<SymptomEntry>? symptoms,
    List<PastConditionEntry>? pastMedicalHistory,
    List<MedicationEntry>? currentMedications,
    List<AllergyEntry>? knownAllergies,
    List<SurgeryEntry>? previousSurgeries,
    List<FamilyHistoryEntry>? familyMedicalHistory,
    List<LifestyleEntry>? relevantLifestyle,
    List<String>? uncertaintiesOrContradictions,
    String? additionalNotes,
  }) {
    return ExtractedClinicalData(
      chiefComplaint: chiefComplaint ?? this.chiefComplaint,
      symptoms: symptoms ?? this.symptoms,
      pastMedicalHistory: pastMedicalHistory ?? this.pastMedicalHistory,
      currentMedications: currentMedications ?? this.currentMedications,
      knownAllergies: knownAllergies ?? this.knownAllergies,
      previousSurgeries: previousSurgeries ?? this.previousSurgeries,
      familyMedicalHistory: familyMedicalHistory ?? this.familyMedicalHistory,
      relevantLifestyle: relevantLifestyle ?? this.relevantLifestyle,
      uncertaintiesOrContradictions:
          uncertaintiesOrContradictions ?? this.uncertaintiesOrContradictions,
      additionalNotes: additionalNotes ?? this.additionalNotes,
    );
  }

  int get totalItemsCount =>
      symptoms.length +
      pastMedicalHistory.length +
      currentMedications.length +
      knownAllergies.length +
      previousSurgeries.length +
      familyMedicalHistory.length +
      relevantLifestyle.length;
}

/// Request body for triggering AI clinical history extraction.
class ClinicalExtractionRequest {
  final bool forceReextract;

  const ClinicalExtractionRequest({this.forceReextract = false});

  Map<String, dynamic> toJson() => {
        'force_reextract': forceReextract,
      };
}

/// Request payload for patient updates to a draft clinical extraction.
class ClinicalExtractionUpdate {
  final ExtractedClinicalData? extractedData;
  final String? patientNotes;

  const ClinicalExtractionUpdate({
    this.extractedData,
    this.patientNotes,
  });

  Map<String, dynamic> toJson() => {
        if (extractedData != null) 'extracted_data': extractedData!.toJson(),
        if (patientNotes != null) 'patient_notes': patientNotes,
      };
}

/// Structured response from the FastAPI clinical extraction endpoints.
@immutable
class ClinicalExtractionResponse {
  final String id;
  final String patientId;
  final String voiceRecordingId;
  final String extractionStatus;
  final String reviewStatus;
  final String? providerName;
  final String? modelName;
  final String? promptVersion;
  final bool isMock;
  final ExtractedClinicalData? extractedData;
  final Map<String, dynamic>? rawExtraction;
  final String? patientNotes;
  final List<String> uncertaintiesOrContradictions;
  final String? errorMessage;
  final DateTime? confirmedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClinicalExtractionResponse({
    required this.id,
    required this.patientId,
    required this.voiceRecordingId,
    required this.extractionStatus,
    required this.reviewStatus,
    this.providerName,
    this.modelName,
    this.promptVersion,
    this.isMock = false,
    this.extractedData,
    this.rawExtraction,
    this.patientNotes,
    this.uncertaintiesOrContradictions = const [],
    this.errorMessage,
    this.confirmedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClinicalExtractionResponse.fromJson(Map<String, dynamic> json) {
    return ClinicalExtractionResponse(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      voiceRecordingId: json['voice_recording_id']?.toString() ?? '',
      extractionStatus: json['extraction_status']?.toString() ?? ExtractionStatuses.pending,
      reviewStatus: json['review_status']?.toString() ?? ReviewStatuses.unreviewed,
      providerName: json['provider_name']?.toString(),
      modelName: json['model_name']?.toString(),
      promptVersion: json['prompt_version']?.toString(),
      isMock: json['is_mock'] == true,
      extractedData: json['extracted_data'] is Map<String, dynamic>
          ? ExtractedClinicalData.fromJson(json['extracted_data'] as Map<String, dynamic>)
          : null,
      rawExtraction: json['raw_extraction'] is Map<String, dynamic>
          ? json['raw_extraction'] as Map<String, dynamic>
          : null,
      patientNotes: json['patient_notes']?.toString(),
      uncertaintiesOrContradictions: (json['uncertainties_or_contradictions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      errorMessage: json['error_message']?.toString(),
      confirmedAt: json['confirmed_at'] != null
          ? DateTime.tryParse(json['confirmed_at'].toString())
          : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'voice_recording_id': voiceRecordingId,
      'extraction_status': extractionStatus,
      'review_status': reviewStatus,
      if (providerName != null) 'provider_name': providerName,
      if (modelName != null) 'model_name': modelName,
      if (promptVersion != null) 'prompt_version': promptVersion,
      'is_mock': isMock,
      if (extractedData != null) 'extracted_data': extractedData!.toJson(),
      if (rawExtraction != null) 'raw_extraction': rawExtraction,
      if (patientNotes != null) 'patient_notes': patientNotes,
      'uncertainties_or_contradictions': uncertaintiesOrContradictions,
      if (errorMessage != null) 'error_message': errorMessage,
      if (confirmedAt != null) 'confirmed_at': confirmedAt!.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ClinicalExtractionResponse copyWith({
    String? id,
    String? patientId,
    String? voiceRecordingId,
    String? extractionStatus,
    String? reviewStatus,
    String? providerName,
    String? modelName,
    String? promptVersion,
    bool? isMock,
    ExtractedClinicalData? extractedData,
    Map<String, dynamic>? rawExtraction,
    String? patientNotes,
    List<String>? uncertaintiesOrContradictions,
    String? errorMessage,
    DateTime? confirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClinicalExtractionResponse(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      voiceRecordingId: voiceRecordingId ?? this.voiceRecordingId,
      extractionStatus: extractionStatus ?? this.extractionStatus,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      providerName: providerName ?? this.providerName,
      modelName: modelName ?? this.modelName,
      promptVersion: promptVersion ?? this.promptVersion,
      isMock: isMock ?? this.isMock,
      extractedData: extractedData ?? this.extractedData,
      rawExtraction: rawExtraction ?? this.rawExtraction,
      patientNotes: patientNotes ?? this.patientNotes,
      uncertaintiesOrContradictions:
          uncertaintiesOrContradictions ?? this.uncertaintiesOrContradictions,
      errorMessage: errorMessage ?? this.errorMessage,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Lifecycle helpers
  bool get isCompleted => extractionStatus == ExtractionStatuses.completed;
  bool get isProcessing => extractionStatus == ExtractionStatuses.processing;
  bool get isPending => extractionStatus == ExtractionStatuses.pending;
  bool get isFailed => extractionStatus == ExtractionStatuses.failed;

  // Review status helpers
  bool get isUnreviewed => reviewStatus == ReviewStatuses.unreviewed;
  bool get isPatientEdited => reviewStatus == ReviewStatuses.patientEdited;
  bool get isConfirmed => reviewStatus == ReviewStatuses.patientConfirmed;

  // Patient action permissions
  bool get canEdit => isCompleted && !isConfirmed;
  bool get canConfirm => isCompleted && !isConfirmed;
}

/// Paginated list of clinical extraction responses.
@immutable
class ClinicalExtractionListResponse {
  final List<ClinicalExtractionResponse> items;
  final int total;
  final int skip;
  final int limit;

  const ClinicalExtractionListResponse({
    required this.items,
    required this.total,
    this.skip = 0,
    this.limit = 50,
  });

  factory ClinicalExtractionListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return ClinicalExtractionListResponse(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ClinicalExtractionResponse.fromJson)
          .toList(),
      total: json['total'] is int ? json['total'] as int : int.tryParse(json['total'].toString()) ?? 0,
      skip: json['skip'] is int ? json['skip'] as int : int.tryParse(json['skip'].toString()) ?? 0,
      limit: json['limit'] is int ? json['limit'] as int : int.tryParse(json['limit'].toString()) ?? 50,
    );
  }
}

/// Response returned when a patient explicitly confirms an extraction.
@immutable
class ClinicalExtractionConfirmResponse {
  final String message;
  final String extractionId;
  final String reviewStatus;
  final DateTime confirmedAt;
  final int stagedRecordsCount;

  const ClinicalExtractionConfirmResponse({
    required this.message,
    required this.extractionId,
    required this.reviewStatus,
    required this.confirmedAt,
    required this.stagedRecordsCount,
  });

  factory ClinicalExtractionConfirmResponse.fromJson(Map<String, dynamic> json) {
    return ClinicalExtractionConfirmResponse(
      message: json['message']?.toString() ?? 'Extraction confirmed successfully',
      extractionId: json['extraction_id']?.toString() ?? '',
      reviewStatus: json['review_status']?.toString() ?? ReviewStatuses.patientConfirmed,
      confirmedAt: DateTime.tryParse(json['confirmed_at']?.toString() ?? '') ?? DateTime.now(),
      stagedRecordsCount: json['staged_records_count'] is int
          ? json['staged_records_count'] as int
          : int.tryParse(json['staged_records_count']?.toString() ?? '0') ?? 0,
    );
  }
}
