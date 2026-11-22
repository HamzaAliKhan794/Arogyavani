import 'package:flutter/foundation.dart';

/// Permitted clinical recording contexts supported by the FastAPI backend.
class VoiceRecordingContexts {
  VoiceRecordingContexts._();

  static const String symptomIntake = 'symptom_intake';
  static const String doctorDictation = 'doctor_dictation';
  static const String consultationAudio = 'consultation_audio';

  static const Set<String> all = {
    symptomIntake,
    doctorDictation,
    consultationAudio,
  };

  static String getDisplayName(String context) {
    switch (context) {
      case symptomIntake:
        return 'Symptom Intake';
      case doctorDictation:
        return 'Doctor Dictation';
      case consultationAudio:
        return 'Consultation Audio';
      default:
        return 'Voice Recording';
    }
  }
}

/// Transcription processing statuses matching backend contract.
class TranscriptionStatuses {
  TranscriptionStatuses._();

  static const String pending = 'pending';
  static const String processing = 'processing';
  static const String completed = 'completed';
  static const String failed = 'failed';

  static const Set<String> all = {
    pending,
    processing,
    completed,
    failed,
  };
}

/// Typed representation of backend `VoiceRecordingResponse`.
///
/// NOTE: Internal `storage_path` and raw `transcription_text` are strictly excluded
/// from this public metadata schema by the backend for security and privacy.
@immutable
class VoiceRecordingModel {
  final String id;
  final String patientId;
  final String? consultationId;
  final String mimeType;
  final int fileSizeBytes;
  final int? durationSeconds;
  final String? languageCode;
  final String recordingContext;
  final String transcriptionStatus;
  final String retentionStatus;
  final DateTime? retainUntil;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? errorMessage;

  const VoiceRecordingModel({
    required this.id,
    required this.patientId,
    this.consultationId,
    required this.mimeType,
    required this.fileSizeBytes,
    this.durationSeconds,
    this.languageCode,
    required this.recordingContext,
    required this.transcriptionStatus,
    this.retentionStatus = 'active',
    this.retainUntil,
    this.createdAt,
    this.updatedAt,
    this.errorMessage,
  });

  VoiceRecordingModel copyWith({
    String? id,
    String? patientId,
    String? consultationId,
    String? mimeType,
    int? fileSizeBytes,
    int? durationSeconds,
    String? languageCode,
    String? recordingContext,
    String? transcriptionStatus,
    String? retentionStatus,
    DateTime? retainUntil,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? errorMessage,
  }) {
    return VoiceRecordingModel(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      consultationId: consultationId ?? this.consultationId,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      languageCode: languageCode ?? this.languageCode,
      recordingContext: recordingContext ?? this.recordingContext,
      transcriptionStatus: transcriptionStatus ?? this.transcriptionStatus,
      retentionStatus: retentionStatus ?? this.retentionStatus,
      retainUntil: retainUntil ?? this.retainUntil,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  bool get isPending => transcriptionStatus == TranscriptionStatuses.pending;
  bool get isProcessing => transcriptionStatus == TranscriptionStatuses.processing;
  bool get isCompleted => transcriptionStatus == TranscriptionStatuses.completed;
  bool get isFailed => transcriptionStatus == TranscriptionStatuses.failed;
  bool get canRetry => isFailed;

  String get formattedDuration {
    if (durationSeconds == null || durationSeconds! <= 0) return '00:00';
    final minutes = (durationSeconds! ~/ 60).toString().padLeft(2, '0');
    final seconds = (durationSeconds! % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get formattedFileSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory VoiceRecordingModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return VoiceRecordingModel(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      consultationId: json['consultation_id']?.toString(),
      mimeType: json['mime_type']?.toString() ?? 'audio/m4a',
      fileSizeBytes: (json['file_size_bytes'] is num)
          ? (json['file_size_bytes'] as num).toInt()
          : 0,
      durationSeconds: (json['duration_seconds'] is num)
          ? (json['duration_seconds'] as num).toInt()
          : null,
      languageCode: json['language_code']?.toString(),
      recordingContext: json['recording_context']?.toString() ??
          VoiceRecordingContexts.symptomIntake,
      transcriptionStatus: json['transcription_status']?.toString() ??
          TranscriptionStatuses.pending,
      retentionStatus: json['retention_status']?.toString() ?? 'active',
      retainUntil: parseDate(json['retain_until']),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
      errorMessage: json['error_message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      if (consultationId != null) 'consultation_id': consultationId,
      'mime_type': mimeType,
      'file_size_bytes': fileSizeBytes,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (languageCode != null) 'language_code': languageCode,
      'recording_context': recordingContext,
      'transcription_status': transcriptionStatus,
      'retention_status': retentionStatus,
      if (retainUntil != null) 'retain_until': retainUntil!.toIso8601String(),
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      if (errorMessage != null) 'error_message': errorMessage,
    };
  }
}

/// Paginated list of voice recordings matching backend `VoiceRecordingListResponse`.
@immutable
class VoiceRecordingListModel {
  final List<VoiceRecordingModel> items;
  final int total;
  final int skip;
  final int limit;

  const VoiceRecordingListModel({
    required this.items,
    required this.total,
    this.skip = 0,
    this.limit = 50,
  });

  factory VoiceRecordingListModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <VoiceRecordingModel>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(VoiceRecordingModel.fromJson(item));
        }
      }
    }

    return VoiceRecordingListModel(
      items: items,
      total: (json['total'] is num) ? (json['total'] as num).toInt() : items.length,
      skip: (json['skip'] is num) ? (json['skip'] as num).toInt() : 0,
      limit: (json['limit'] is num) ? (json['limit'] as num).toInt() : 50,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'items': items.map((i) => i.toJson()).toList(),
      'total': total,
      'skip': skip,
      'limit': limit,
    };
  }
}

/// Generated transcript schema matching backend `VoiceTranscriptResponse`.
@immutable
class VoiceTranscriptModel {
  final String recordingId;
  final String patientId;
  final String transcriptionStatus;
  final String transcriptionText;
  final double? transcriptionConfidence;
  final String? transcriptionService;
  final String? languageCode;
  final String reviewStatus;
  final String disclaimer;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const VoiceTranscriptModel({
    required this.recordingId,
    required this.patientId,
    this.transcriptionStatus = 'completed',
    required this.transcriptionText,
    this.transcriptionConfidence,
    this.transcriptionService,
    this.languageCode,
    this.reviewStatus = 'unreviewed',
    this.disclaimer = 'Unreviewed draft; not a verified clinical record or diagnosis',
    this.createdAt,
    this.updatedAt,
  });

  factory VoiceTranscriptModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    double? parseDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    return VoiceTranscriptModel(
      recordingId: json['recording_id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      transcriptionStatus: json['transcription_status']?.toString() ?? 'completed',
      transcriptionText: json['transcription_text']?.toString() ?? '',
      transcriptionConfidence: parseDouble(json['transcription_confidence']),
      transcriptionService: json['transcription_service']?.toString(),
      languageCode: json['language_code']?.toString(),
      reviewStatus: json['review_status']?.toString() ?? 'unreviewed',
      disclaimer: json['disclaimer']?.toString() ??
          'Unreviewed draft; not a verified clinical record or diagnosis',
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'recording_id': recordingId,
      'patient_id': patientId,
      'transcription_status': transcriptionStatus,
      'transcription_text': transcriptionText,
      if (transcriptionConfidence != null) 'transcription_confidence': transcriptionConfidence,
      if (transcriptionService != null) 'transcription_service': transcriptionService,
      if (languageCode != null) 'language_code': languageCode,
      'review_status': reviewStatus,
      'disclaimer': disclaimer,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}

/// Response schema for retry matching backend `VoiceRecordingRetryResponse`.
@immutable
class VoiceRecordingRetryModel {
  final String status;
  final String message;
  final VoiceRecordingModel recording;

  const VoiceRecordingRetryModel({
    required this.status,
    required this.message,
    required this.recording,
  });

  factory VoiceRecordingRetryModel.fromJson(Map<String, dynamic> json) {
    return VoiceRecordingRetryModel(
      status: json['status']?.toString() ?? 'accepted',
      message: json['message']?.toString() ?? 'Transcription retry scheduled successfully',
      recording: VoiceRecordingModel.fromJson(
        (json['recording'] is Map<String, dynamic>)
            ? json['recording'] as Map<String, dynamic>
            : <String, dynamic>{},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'recording': recording.toJson(),
    };
  }
}
