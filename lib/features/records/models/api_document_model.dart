import 'package:flutter/foundation.dart';
import 'medical_record_model.dart';

/// Categories supported by the backend medical document module.
class ApiDocumentCategories {
  ApiDocumentCategories._();

  static const String prescription = 'prescription';
  static const String labReport = 'lab_report';
  static const String radiologyScan = 'radiology_scan';
  static const String dischargeSummary = 'discharge_summary';
  static const String insurance = 'insurance';
  static const String other = 'other';

  static const Set<String> all = {
    prescription,
    labReport,
    radiologyScan,
    dischargeSummary,
    insurance,
    other,
  };

  static String getDisplayName(String category) {
    switch (category) {
      case prescription:
        return 'Prescription';
      case labReport:
        return 'Lab Report';
      case radiologyScan:
        return 'Scan / Imaging';
      case dischargeSummary:
        return 'Discharge Summary';
      case insurance:
        return 'Insurance';
      case other:
      default:
        return 'Other';
    }
  }

  static DocumentCategory toUiCategory(String backendCategory) {
    switch (backendCategory) {
      case labReport:
        return DocumentCategory.labReport;
      case prescription:
        return DocumentCategory.prescription;
      case radiologyScan:
        return DocumentCategory.scanOrXray;
      case dischargeSummary:
        return DocumentCategory.dischargeSummary;
      case other:
      case insurance:
      default:
        return DocumentCategory.other;
    }
  }

  static String fromUiCategory(DocumentCategory uiCategory) {
    switch (uiCategory) {
      case DocumentCategory.labReport:
        return labReport;
      case DocumentCategory.prescription:
        return prescription;
      case DocumentCategory.scanOrXray:
        return radiologyScan;
      case DocumentCategory.dischargeSummary:
        return dischargeSummary;
      case DocumentCategory.other:
        return other;
    }
  }
}

/// Permitted MIME types for document upload.
class ApiDocumentMimeTypes {
  ApiDocumentMimeTypes._();

  static const String pdf = 'application/pdf';
  static const String jpeg = 'image/jpeg';
  static const String png = 'image/png';

  static const Set<String> all = {pdf, jpeg, png};

  static String getFileType(String mimeType) {
    switch (mimeType.toLowerCase()) {
      case pdf:
        return 'PDF';
      case jpeg:
      case 'image/jpg':
        return 'JPG';
      case png:
        return 'PNG';
      default:
        return 'DOC';
    }
  }

  static String getMimeTypeFromFilename(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) return pdf;
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return jpeg;
    if (lower.endsWith('.png')) return png;
    return 'application/octet-stream';
  }
}

/// Typed representation of backend `MedicalDocumentResponse`.
///
/// NOTE: As per security requirements, internal `storage_path` is strictly excluded
/// by the backend response schema.
@immutable
class ApiMedicalDocument {
  final String id;
  final String patientId;
  final String? consultationId;
  final String documentCategory;
  final String title;
  final String originalFilename;
  final int fileSizeBytes;
  final String mimeType;
  final DateTime? documentDate;
  final String? issuingFacilityOrDoctor;
  final String ocrStatus;
  final double? ocrConfidence;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ApiMedicalDocument({
    required this.id,
    required this.patientId,
    this.consultationId,
    required this.documentCategory,
    required this.title,
    required this.originalFilename,
    required this.fileSizeBytes,
    required this.mimeType,
    this.documentDate,
    this.issuingFacilityOrDoctor,
    this.ocrStatus = 'unprocessed',
    this.ocrConfidence,
    this.createdAt,
    this.updatedAt,
  });

  factory ApiMedicalDocument.fromJson(Map<String, dynamic> json) {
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

    return ApiMedicalDocument(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      consultationId: json['consultation_id']?.toString(),
      documentCategory: json['document_category']?.toString() ?? ApiDocumentCategories.other,
      title: json['title']?.toString() ?? 'Untitled Document',
      originalFilename: json['original_filename']?.toString() ?? 'document',
      fileSizeBytes: (json['file_size_bytes'] is num) ? (json['file_size_bytes'] as num).toInt() : 0,
      mimeType: json['mime_type']?.toString() ?? 'application/pdf',
      documentDate: parseDate(json['document_date']),
      issuingFacilityOrDoctor: json['issuing_facility_or_doctor']?.toString(),
      ocrStatus: json['ocr_status']?.toString() ?? 'unprocessed',
      ocrConfidence: parseDouble(json['ocr_confidence']),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      if (consultationId != null) 'consultation_id': consultationId,
      'document_category': documentCategory,
      'title': title,
      'original_filename': originalFilename,
      'file_size_bytes': fileSizeBytes,
      'mime_type': mimeType,
      if (documentDate != null)
        'document_date':
            '${documentDate!.year.toString().padLeft(4, '0')}-${documentDate!.month.toString().padLeft(2, '0')}-${documentDate!.day.toString().padLeft(2, '0')}',
      if (issuingFacilityOrDoctor != null) 'issuing_facility_or_doctor': issuingFacilityOrDoctor,
      'ocr_status': ocrStatus,
      if (ocrConfidence != null) 'ocr_confidence': ocrConfidence,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  /// Formatted file size string for display (e.g. "1.5 MB").
  String get formattedFileSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Display file type (PDF, JPG, PNG).
  String get fileType => ApiDocumentMimeTypes.getFileType(mimeType);

  /// Converts this backend DTO to the UI-facing [MedicalDocument] entity.
  MedicalDocument toMedicalDocument() {
    return MedicalDocument(
      id: id,
      title: title,
      category: ApiDocumentCategories.toUiCategory(documentCategory),
      doctorOrLab: issuingFacilityOrDoctor ?? 'Self Uploaded',
      hospitalOrClinic: 'MediAssist Health Vault',
      documentDate: documentDate ?? (createdAt ?? DateTime.now()),
      uploadDate: createdAt ?? DateTime.now(),
      fileSize: formattedFileSize,
      fileType: fileType,
      tags: [
        '#${ApiDocumentCategories.getDisplayName(documentCategory).replaceAll(' ', '')}',
        if (ocrStatus == 'completed') '#OCRVerified',
      ],
      notes: issuingFacilityOrDoctor != null ? 'Issued by: $issuingFacilityOrDoctor' : null,
    );
  }
}

/// Paginated list response matching backend `MedicalDocumentListResponse`.
@immutable
class ApiMedicalDocumentList {
  final List<ApiMedicalDocument> items;
  final int total;
  final int skip;
  final int limit;

  const ApiMedicalDocumentList({
    required this.items,
    required this.total,
    this.skip = 0,
    this.limit = 50,
  });

  factory ApiMedicalDocumentList.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <ApiMedicalDocument>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(ApiMedicalDocument.fromJson(item));
        }
      }
    }

    return ApiMedicalDocumentList(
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

/// Schema for short-lived private signed document download URLs matching
/// backend `MedicalDocumentDownloadResponse`.
@immutable
class ApiMedicalDocumentDownload {
  final String documentId;
  final String title;
  final String originalFilename;
  final String mimeType;
  final String downloadUrl;
  final int expiresInSeconds;
  final DateTime expiresAt;

  const ApiMedicalDocumentDownload({
    required this.documentId,
    required this.title,
    required this.originalFilename,
    required this.mimeType,
    required this.downloadUrl,
    required this.expiresInSeconds,
    required this.expiresAt,
  });

  factory ApiMedicalDocumentDownload.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now().add(const Duration(seconds: 900));
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return DateTime.now().add(const Duration(seconds: 900));
      }
    }

    return ApiMedicalDocumentDownload(
      documentId: json['document_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      originalFilename: json['original_filename']?.toString() ?? '',
      mimeType: json['mime_type']?.toString() ?? 'application/octet-stream',
      downloadUrl: json['download_url']?.toString() ?? '',
      expiresInSeconds: (json['expires_in_seconds'] is num)
          ? (json['expires_in_seconds'] as num).toInt()
          : 900,
      expiresAt: parseDate(json['expires_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'document_id': documentId,
      'title': title,
      'original_filename': originalFilename,
      'mime_type': mimeType,
      'download_url': downloadUrl,
      'expires_in_seconds': expiresInSeconds,
      'expires_at': expiresAt.toIso8601String(),
    };
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

/// Response schema for document deletion matching backend `MedicalDocumentDeleteResponse`.
@immutable
class ApiMedicalDocumentDelete {
  final String status;
  final String message;
  final String documentId;

  const ApiMedicalDocumentDelete({
    required this.status,
    required this.message,
    required this.documentId,
  });

  factory ApiMedicalDocumentDelete.fromJson(Map<String, dynamic> json) {
    return ApiMedicalDocumentDelete(
      status: json['status']?.toString() ?? 'success',
      message: json['message']?.toString() ?? 'Document deleted successfully',
      documentId: json['document_id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'document_id': documentId,
    };
  }
}
