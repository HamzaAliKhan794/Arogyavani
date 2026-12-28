import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../auth/models/auth_state.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/api_document_remote_data_source.dart';
import '../data/document_remote_data_source.dart';
import '../data/document_repository.dart';
import '../data/fake_document_remote_data_source.dart';
import '../models/api_document_model.dart';
import '../models/medical_record_model.dart';
import '../services/document_file_service.dart';

/// Provider for the remote medical documents data source.
final documentRemoteDataSourceProvider = Provider<DocumentRemoteDataSource>((ref) {
  if (ApiConfig.isMockAuthEnabled) {
    return FakeDocumentRemoteDataSource();
  }
  final client = ref.watch(apiClientProvider);
  return ApiDocumentRemoteDataSource(apiClient: client);
});

/// Provider for the medical documents repository.
final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final remote = ref.watch(documentRemoteDataSourceProvider);
  final authRepo = ref.watch(authRepositoryProvider);
  return DocumentRepository(
    remoteDataSource: remote,
    authRepository: authRepo,
  );
});

/// Draft document being prepared for upload
@immutable
class UploadDraft {
  final String title;
  final DocumentCategory category;
  final String doctorOrLab;
  final String hospitalOrClinic;
  final DateTime documentDate;
  final String fileName;
  final String fileType;
  final String fileSize;
  final List<String> tags;
  final String? notes;
  final bool isUploading;
  final Uint8List? fileBytes;
  final int? fileSizeBytes;
  final String? mimeType;
  final String? consultationId;

  const UploadDraft({
    this.title = '',
    this.category = DocumentCategory.labReport,
    this.doctorOrLab = '',
    this.hospitalOrClinic = '',
    required this.documentDate,
    this.fileName = '',
    this.fileType = 'PDF',
    this.fileSize = '1.2 MB',
    this.tags = const [],
    this.notes,
    this.isUploading = false,
    this.fileBytes,
    this.fileSizeBytes,
    this.mimeType,
    this.consultationId,
  });

  bool get hasFile => fileBytes != null && fileBytes!.isNotEmpty;

  UploadDraft copyWith({
    String? title,
    DocumentCategory? category,
    String? doctorOrLab,
    String? hospitalOrClinic,
    DateTime? documentDate,
    String? fileName,
    String? fileType,
    String? fileSize,
    List<String>? tags,
    String? notes,
    bool? isUploading,
    Uint8List? fileBytes,
    int? fileSizeBytes,
    String? mimeType,
    String? consultationId,
  }) {
    return UploadDraft(
      title: title ?? this.title,
      category: category ?? this.category,
      doctorOrLab: doctorOrLab ?? this.doctorOrLab,
      hospitalOrClinic: hospitalOrClinic ?? this.hospitalOrClinic,
      documentDate: documentDate ?? this.documentDate,
      fileName: fileName ?? this.fileName,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      tags: tags ?? this.tags,
      notes: notes ?? this.notes,
      isUploading: isUploading ?? this.isUploading,
      fileBytes: fileBytes ?? this.fileBytes,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      mimeType: mimeType ?? this.mimeType,
      consultationId: consultationId ?? this.consultationId,
    );
  }
}

/// Medical Records Master State
@immutable
class MedicalRecordsState {
  final List<OpdVisit> opdVisits;
  final List<LabReport> labReports;
  final List<PrescriptionRecord> prescriptions;
  final List<MedicalDocument> uploadedDocuments;
  final DoctorShareSession activeShareSession;
  final UploadDraft uploadDraft;
  final String selectedCategory; // "All", "Visits", "Labs", "Prescriptions", "Uploads"
  final String searchQuery;
  final bool isLoadingDocuments;
  final String? documentsError;
  final bool isUploading;
  final double? uploadProgress;
  final String? uploadError;
  final bool isDeleting;
  final String? deleteError;
  final List<ApiMedicalDocument> apiDocuments;
  final ApiMedicalDocumentDownload? activeDownload;
  final bool isMock;
  final List<String> reminders;

  const MedicalRecordsState({
    required this.opdVisits,
    required this.labReports,
    required this.prescriptions,
    required this.uploadedDocuments,
    required this.activeShareSession,
    required this.uploadDraft,
    this.selectedCategory = 'Timeline',
    this.searchQuery = '',
    this.isLoadingDocuments = false,
    this.documentsError,
    this.isUploading = false,
    this.uploadProgress,
    this.uploadError,
    this.isDeleting = false,
    this.deleteError,
    this.apiDocuments = const [],
    this.activeDownload,
    this.isMock = false,
    this.reminders = const [],
  });

  MedicalRecordsState copyWith({
    List<OpdVisit>? opdVisits,
    List<LabReport>? labReports,
    List<PrescriptionRecord>? prescriptions,
    List<MedicalDocument>? uploadedDocuments,
    DoctorShareSession? activeShareSession,
    UploadDraft? uploadDraft,
    String? selectedCategory,
    String? searchQuery,
    bool? isLoadingDocuments,
    String? documentsError,
    bool clearDocumentsError = false,
    bool? isUploading,
    double? uploadProgress,
    bool clearUploadProgress = false,
    String? uploadError,
    bool clearUploadError = false,
    bool? isDeleting,
    String? deleteError,
    bool clearDeleteError = false,
    List<ApiMedicalDocument>? apiDocuments,
    ApiMedicalDocumentDownload? activeDownload,
    bool clearActiveDownload = false,
    bool? isMock,
    List<String>? reminders,
  }) {
    return MedicalRecordsState(
      opdVisits: opdVisits ?? this.opdVisits,
      labReports: labReports ?? this.labReports,
      prescriptions: prescriptions ?? this.prescriptions,
      uploadedDocuments: uploadedDocuments ?? this.uploadedDocuments,
      activeShareSession: activeShareSession ?? this.activeShareSession,
      uploadDraft: uploadDraft ?? this.uploadDraft,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoadingDocuments: isLoadingDocuments ?? this.isLoadingDocuments,
      documentsError: clearDocumentsError ? null : (documentsError ?? this.documentsError),
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: clearUploadProgress ? null : (uploadProgress ?? this.uploadProgress),
      uploadError: clearUploadError ? null : (uploadError ?? this.uploadError),
      isDeleting: isDeleting ?? this.isDeleting,
      deleteError: clearDeleteError ? null : (deleteError ?? this.deleteError),
      apiDocuments: apiDocuments ?? this.apiDocuments,
      activeDownload: clearActiveDownload ? null : (activeDownload ?? this.activeDownload),
      isMock: isMock ?? this.isMock,
      reminders: reminders ?? this.reminders,
    );
  }
}

class MedicalRecordsNotifier extends Notifier<MedicalRecordsState> {
  Timer? _countdownTimer;

  @override
  MedicalRecordsState build() {
    final isMock = ApiConfig.isMockAuthEnabled;

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (!isMock && next.isAuthenticated && !(previous?.isAuthenticated ?? false)) {
        loadDocuments();
      } else if (!next.isAuthenticated && (previous?.isAuthenticated ?? false)) {
        state = state.copyWith(
          apiDocuments: const [],
          uploadedDocuments: const [],
          clearDocumentsError: true,
          clearUploadError: true,
          clearDeleteError: true,
        );
      }
    });

    ref.onDispose(() {
      _countdownTimer?.cancel();
    });
    _startTimer();

    List<String> restoredReminders = const [];
    final rawReminders = LocalStorageBridge.load('reminders');
    if (rawReminders != null) {
      try {
        final decoded = jsonDecode(rawReminders) as List<dynamic>;
        restoredReminders = decoded.map((e) => e.toString()).toList();
      } catch (_) {}
    }

    List<OpdVisit> restoredVisits = const [];
    final rawVisits = LocalStorageBridge.load('opd_visits');
    if (rawVisits != null) {
      try {
        final decoded = jsonDecode(rawVisits) as List<dynamic>;
        restoredVisits = decoded.map((e) {
          final m = e as Map<String, dynamic>;
          return OpdVisit(
            id: m['id']?.toString() ?? '',
            tokenNumber: m['tokenNumber']?.toString() ?? 'Live Intake',
            doctorName: m['doctorName']?.toString() ?? 'Pending Doctor Review',
            specialty: m['specialty']?.toString() ?? 'AI Voice Intake',
            clinicOrHospital: m['clinicOrHospital']?.toString() ?? 'MediAssist OPD',
            visitDate: DateTime.tryParse(m['visitDate']?.toString() ?? '') ?? DateTime.now(),
            visitTime: m['visitTime']?.toString() ?? '',
            status: OpdVisitStatus.waitingInQueue,
            chiefComplaints: (m['chiefComplaints'] as List<dynamic>?)?.map((c) => c.toString()).toList() ?? const [],
            diagnosis: m['diagnosis']?.toString() ?? 'Awaiting physician review',
            soapSummaryAvailable: true,
          );
        }).toList();
      } catch (_) {}
    }

    return MedicalRecordsState(
      opdVisits: restoredVisits,
      labReports: _restoreLabReports(),
      prescriptions: _restorePrescriptions(),
      uploadedDocuments: const [],
      activeShareSession: _createDefaultShareSession(),
      uploadDraft: UploadDraft(documentDate: DateTime.now()),
      isMock: isMock,
      reminders: restoredReminders,
    );
  }

  static List<LabReport> _restoreLabReports() {
    final raw = LocalStorageBridge.load('lab_reports');
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) {
        final m = e as Map<String, dynamic>;
        final params = (m['parameters'] as List<dynamic>? ?? []).map((p) {
          final pm = p as Map<String, dynamic>;
          return LabParameter(
            name: pm['name']?.toString() ?? '',
            value: pm['value']?.toString() ?? '',
            unit: pm['unit']?.toString() ?? '',
            referenceRange: pm['referenceRange']?.toString() ?? '',
            isAbnormal: pm['isAbnormal'] == true,
          );
        }).toList();
        return LabReport(
          id: m['id']?.toString() ?? '',
          testName: m['testName']?.toString() ?? 'Lab Report',
          testCategory: m['testCategory']?.toString() ?? 'Biochemistry',
          labName: m['labName']?.toString() ?? 'Uploaded Report',
          testDate: DateTime.tryParse(m['testDate']?.toString() ?? '') ?? DateTime.now(),
          status: params.any((p) => p.isAbnormal) ? LabReportStatus.attentionNeeded : LabReportStatus.normal,
          resultSummary: m['resultSummary']?.toString() ?? '',
          parameters: params,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static List<PrescriptionRecord> _restorePrescriptions() {
    final raw = LocalStorageBridge.load('prescriptions');
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) {
        final m = e as Map<String, dynamic>;
        final meds = (m['medications'] as List<dynamic>? ?? []).map((med) {
          final mm = med as Map<String, dynamic>;
          return MedicationItem(
            name: mm['name']?.toString() ?? '',
            dosage: mm['dosage']?.toString() ?? '',
            frequency: mm['frequency']?.toString() ?? '',
            duration: mm['duration']?.toString() ?? '',
            instructions: mm['instructions']?.toString() ?? '',
          );
        }).toList();
        final dt = DateTime.tryParse(m['prescribedDate']?.toString() ?? '') ?? DateTime.now();
        return PrescriptionRecord(
          id: m['id']?.toString() ?? '',
          doctorName: m['doctorName']?.toString() ?? 'Doctor',
          specialty: m['specialty']?.toString() ?? 'OCR Extracted',
          clinicName: m['clinicName']?.toString() ?? 'Uploaded Rx',
          prescribedDate: dt,
          validUntil: dt.add(const Duration(days: 30)),
          diagnosis: m['diagnosis']?.toString() ?? 'Prescription extracted via Gemini OCR',
          medications: meds,
          doctorRegistrationNo: m['doctorRegistrationNo']?.toString() ?? 'Uploaded',
          isDigitallySigned: false,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Adds an OCR-parsed Lab Report and persists it in localStorage.
  void addLabReport(LabReport report) {
    final updated = [report, ...state.labReports];
    state = state.copyWith(labReports: updated);
    try {
      final encoded = updated.map((l) => {
            'id': l.id,
            'testName': l.testName,
            'testCategory': l.testCategory,
            'labName': l.labName,
            'testDate': l.testDate.toIso8601String(),
            'resultSummary': l.resultSummary,
            'parameters': l.parameters.map((p) => {
                  'name': p.name,
                  'value': p.value,
                  'unit': p.unit,
                  'referenceRange': p.referenceRange,
                  'isAbnormal': p.isAbnormal,
                }).toList(),
          }).toList();
      LocalStorageBridge.save('lab_reports', jsonEncode(encoded));
    } catch (_) {}
  }

  /// Adds an OCR-parsed Prescription and persists it in localStorage.
  void addPrescription(PrescriptionRecord rx) {
    final updated = [rx, ...state.prescriptions];
    state = state.copyWith(prescriptions: updated);
    try {
      final encoded = updated.map((r) => {
            'id': r.id,
            'doctorName': r.doctorName,
            'specialty': r.specialty,
            'clinicName': r.clinicName,
            'prescribedDate': r.prescribedDate.toIso8601String(),
            'diagnosis': r.diagnosis,
            'doctorRegistrationNo': r.doctorRegistrationNo,
            'medications': r.medications.map((m) => {
                  'name': m.name,
                  'dosage': m.dosage,
                  'frequency': m.frequency,
                  'duration': m.duration,
                  'instructions': m.instructions,
                }).toList(),
          }).toList();
      LocalStorageBridge.save('prescriptions', jsonEncode(encoded));
    } catch (_) {}
  }

  /// Adds a real AI Scribe intake to OPD Visits and persists it in localStorage.
  void addOpdVisitFromReport({
    required String tokenNumber,
    required List<String> chiefComplaints,
    required String provisionalAssessment,
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final visit = OpdVisit(
      id: 'visit-${now.millisecondsSinceEpoch}',
      tokenNumber: tokenNumber,
      doctorName: 'Pending Doctor Review',
      specialty: 'AI Voice Intake',
      clinicOrHospital: 'MediAssist OPD',
      visitDate: now,
      visitTime: '$hh:$mm',
      status: OpdVisitStatus.waitingInQueue,
      chiefComplaints: chiefComplaints,
      diagnosis: provisionalAssessment,
      soapSummaryAvailable: true,
    );
    final updated = [visit, ...state.opdVisits];
    state = state.copyWith(opdVisits: updated);
    try {
      final encoded = updated.map((v) => {
            'id': v.id,
            'tokenNumber': v.tokenNumber,
            'doctorName': v.doctorName,
            'specialty': v.specialty,
            'clinicOrHospital': v.clinicOrHospital,
            'visitDate': v.visitDate.toIso8601String(),
            'visitTime': v.visitTime,
            'chiefComplaints': v.chiefComplaints,
            'diagnosis': v.diagnosis,
          }).toList();
      LocalStorageBridge.save('opd_visits', jsonEncode(encoded));
    } catch (_) {}
  }

  /// Saves a medicine reminder and persists it in browser localStorage.
  void addReminder(String reminderLabel) {
    final trimmed = reminderLabel.trim();
    if (trimmed.isEmpty) return;
    if (state.reminders.contains(trimmed)) return;
    final updated = [trimmed, ...state.reminders];
    state = state.copyWith(reminders: updated);
    LocalStorageBridge.save('reminders', jsonEncode(updated));
  }

  /// Removes a medicine reminder and persists the update in browser localStorage.
  void removeReminder(String reminderLabel) {
    final updated = state.reminders.where((r) => r != reminderLabel).toList();
    state = state.copyWith(reminders: updated);
    LocalStorageBridge.save('reminders', jsonEncode(updated));
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.activeShareSession.status == ShareSessionStatus.active ||
          state.activeShareSession.status == ShareSessionStatus.accessed) {
        if (state.activeShareSession.isExpired) {
          state = state.copyWith(
            activeShareSession: state.activeShareSession.copyWith(
              status: ShareSessionStatus.expired,
            ),
          );
        } else {
          // Trigger rebuild to update countdown display
          state = state.copyWith(
            activeShareSession: state.activeShareSession.copyWith(),
          );
        }
      }
    });
  }

  // --- Filtering & Searching ---
  void setSelectedCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  // --- Document Upload Draft Operations ---
  void setDraftTitle(String title) {
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(title: title));
  }

  void setDraftCategory(DocumentCategory category) {
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(category: category));
  }

  void setDraftDoctor(String doctorOrLab) {
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(doctorOrLab: doctorOrLab));
  }

  void setDraftHospital(String hospital) {
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(hospitalOrClinic: hospital));
  }

  void setDraftDate(DateTime date) {
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(documentDate: date));
  }

  void addDraftTag(String tag) {
    if (!state.uploadDraft.tags.contains(tag)) {
      final updated = [...state.uploadDraft.tags, tag];
      state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(tags: updated));
    }
  }

  void removeDraftTag(String tag) {
    final updated = state.uploadDraft.tags.where((t) => t != tag).toList();
    state = state.copyWith(uploadDraft: state.uploadDraft.copyWith(tags: updated));
  }

  void pickSimulatedFile({
    required String fileName,
    required String fileType,
    required String fileSize,
    String? defaultTitle,
    DocumentCategory? defaultCategory,
  }) {
    final mime = ApiDocumentMimeTypes.getMimeTypeFromFilename(fileName);
    final sample = DocumentFileService.createSampleFile(
      filename: fileName,
      mimeType: mime,
    );

    state = state.copyWith(
      uploadDraft: state.uploadDraft.copyWith(
        fileName: fileName,
        fileType: fileType,
        fileSize: fileSize,
        fileBytes: sample.bytes,
        fileSizeBytes: sample.sizeBytes,
        mimeType: mime,
        title: defaultTitle ?? state.uploadDraft.title,
        category: defaultCategory ?? state.uploadDraft.category,
      ),
      clearUploadError: true,
    );
  }

  /// Sets a concrete selected document file into the draft state.
  void setDraftFile(SelectedDocumentFile file) {
    state = state.copyWith(
      uploadDraft: state.uploadDraft.copyWith(
        fileName: file.filename,
        fileType: file.fileType,
        fileSize: file.formattedSize,
        fileBytes: file.bytes,
        fileSizeBytes: file.sizeBytes,
        mimeType: file.mimeType,
      ),
      clearUploadError: true,
    );
  }

  /// Loads documents from the FastAPI backend.
  Future<bool> loadDocuments({String? category, bool force = false}) async {
    if (state.isLoadingDocuments && !force) return false;

    final isMock = state.isMock;

    if (isMock) {
      state = state.copyWith(
        uploadedDocuments: _initialDocuments,
        isLoadingDocuments: false,
        clearDocumentsError: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoadingDocuments: true,
      clearDocumentsError: true,
    );

    try {
      final repo = ref.read(documentRepositoryProvider);
      final list = await repo.listDocuments(category: category);
      final uiDocs = list.items.map((d) => d.toMedicalDocument()).toList();

      state = state.copyWith(
        apiDocuments: list.items,
        uploadedDocuments: uiDocs,
        isLoadingDocuments: false,
        clearDocumentsError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingDocuments: false,
        documentsError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoadingDocuments: false,
        documentsError: 'Unable to connect to MediAssist backend to load documents.',
      );
      return false;
    }
  }

  /// Finalize saving draft to document records (Offline / Mock fallback)
  void saveDraftToRecords() {
    final draft = state.uploadDraft;
    final newDoc = MedicalDocument(
      id: 'DOC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: draft.title.isNotEmpty ? draft.title : (draft.fileName.isNotEmpty ? draft.fileName : 'Uploaded Health Record'),
      category: draft.category,
      doctorOrLab: draft.doctorOrLab.isNotEmpty ? draft.doctorOrLab : 'Self Uploaded',
      hospitalOrClinic: draft.hospitalOrClinic.isNotEmpty ? draft.hospitalOrClinic : 'MediAssist Vault',
      documentDate: draft.documentDate,
      uploadDate: DateTime.now(),
      fileSize: draft.fileSize,
      fileType: draft.fileType,
      tags: draft.tags.isNotEmpty ? draft.tags : ['#UploadedRecord'],
      notes: draft.notes,
    );

    state = state.copyWith(
      uploadedDocuments: [newDoc, ...state.uploadedDocuments],
      uploadDraft: UploadDraft(documentDate: DateTime.now()),
    );
  }

  /// Uploads the current draft document to the real backend with pre-upload validation.
  Future<bool> uploadDraftDocument() async {
    final draft = state.uploadDraft;
    if (state.isUploading) return false;

    // Resolve bytes and metadata
    final filename = draft.fileName.isNotEmpty ? draft.fileName : 'unnamed_document.pdf';
    final mime = draft.mimeType ?? ApiDocumentMimeTypes.getMimeTypeFromFilename(filename);
    final bytes = draft.fileBytes ?? DocumentFileService.createSampleFile(filename: filename, mimeType: mime).bytes;

    // Enforce pre-upload validation: empty check, 10MB limit, format check
    try {
      DocumentFileService.validatePreUpload(
        bytes: bytes,
        filename: filename,
        mimeType: mime,
      );
    } on ApiException catch (e) {
      state = state.copyWith(uploadError: e.message);
      return false;
    }

    final isMock = state.isMock;

    if (isMock) {
      saveDraftToRecords();
      return true;
    }

    state = state.copyWith(
      isUploading: true,
      uploadProgress: 0.0,
      clearUploadError: true,
    );

    try {
      final repo = ref.read(documentRepositoryProvider);
      final backendCategory = ApiDocumentCategories.fromUiCategory(draft.category);

      final doc = await repo.uploadDocument(
        fileBytes: bytes,
        filename: filename,
        mimeType: mime,
        category: backendCategory,
        title: draft.title.isNotEmpty ? draft.title : null,
        documentDate: draft.documentDate,
        issuingFacilityOrDoctor: draft.doctorOrLab.isNotEmpty ? draft.doctorOrLab : null,
        consultationId: draft.consultationId,
        onProgress: (sent, total) {
          if (total > 0) {
            state = state.copyWith(uploadProgress: sent / total);
          }
        },
      );

      final uiDoc = doc.toMedicalDocument();
      state = state.copyWith(
        apiDocuments: [doc, ...state.apiDocuments],
        uploadedDocuments: [uiDoc, ...state.uploadedDocuments],
        isUploading: false,
        clearUploadProgress: true,
        clearUploadError: true,
        uploadDraft: UploadDraft(documentDate: DateTime.now()),
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isUploading: false,
        clearUploadProgress: true,
        uploadError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isUploading: false,
        clearUploadProgress: true,
        uploadError: 'Failed to upload document. Please check your network connection.',
      );
      return false;
    }
  }

  /// Generates a time-bounded cryptographic signed URL to download a private medical document.
  Future<ApiMedicalDocumentDownload?> getDownloadUrl(String documentId) async {
    final isMock = state.isMock;

    if (isMock) {
      final download = ApiMedicalDocumentDownload(
        documentId: documentId,
        title: 'Offline Document',
        originalFilename: 'document.pdf',
        mimeType: 'application/pdf',
        downloadUrl: 'https://mock.mediassist.local/download/$documentId',
        expiresInSeconds: 900,
        expiresAt: DateTime.now().add(const Duration(seconds: 900)),
      );
      state = state.copyWith(activeDownload: download);
      return download;
    }

    try {
      final repo = ref.read(documentRepositoryProvider);
      final download = await repo.getDownloadUrl(documentId);
      state = state.copyWith(activeDownload: download);
      return download;
    } on ApiException catch (e) {
      state = state.copyWith(documentsError: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(documentsError: 'Failed to generate download URL.');
      return null;
    }
  }

  /// Permanently deletes a medical document from database and private storage.
  Future<bool> deleteDocument(String documentId) async {
    state = state.copyWith(isDeleting: true, clearDeleteError: true);

    final isMock = state.isMock;

    if (isMock) {
      state = state.copyWith(
        uploadedDocuments: state.uploadedDocuments.where((d) => d.id != documentId).toList(),
        isDeleting: false,
      );
      return true;
    }

    try {
      final repo = ref.read(documentRepositoryProvider);
      await repo.deleteDocument(documentId);

      state = state.copyWith(
        apiDocuments: state.apiDocuments.where((d) => d.id != documentId).toList(),
        uploadedDocuments: state.uploadedDocuments.where((d) => d.id != documentId).toList(),
        isDeleting: false,
        clearDeleteError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isDeleting: false,
        deleteError: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isDeleting: false,
        deleteError: 'Failed to delete document. Please try again.',
      );
      return false;
    }
  }

  void clearUploadError() {
    state = state.copyWith(clearUploadError: true);
  }

  void clearDocumentsError() {
    state = state.copyWith(clearDocumentsError: true);
  }

  void clearDeleteError() {
    state = state.copyWith(clearDeleteError: true);
  }

  // --- Doctor QR Sharing Operations ---
  void configureShareOptions({
    bool? shareSoapSummary,
    bool? shareChiefComplaints,
    bool? shareRecentVisits,
    bool? shareLabReports,
    bool? sharePrescriptions,
    bool? shareUploadedDocuments,
    Duration? duration,
  }) {
    final cur = state.activeShareSession;
    final total = duration ?? cur.totalDuration;
    final expires = DateTime.now().add(total);
    final newPin = 'AV-${1000 + Random().nextInt(9000)}';

    state = state.copyWith(
      activeShareSession: cur.copyWith(
        accessPin: newPin,
        shareSoapSummary: shareSoapSummary ?? cur.shareSoapSummary,
        shareChiefComplaints: shareChiefComplaints ?? cur.shareChiefComplaints,
        shareRecentVisits: shareRecentVisits ?? cur.shareRecentVisits,
        shareLabReports: shareLabReports ?? cur.shareLabReports,
        sharePrescriptions: sharePrescriptions ?? cur.sharePrescriptions,
        shareUploadedDocuments: shareUploadedDocuments ?? cur.shareUploadedDocuments,
        totalDuration: total,
        expiresAt: expires,
        status: ShareSessionStatus.active,
      ),
    );
  }

  void extendSessionTime([Duration extension = const Duration(minutes: 15)]) {
    final cur = state.activeShareSession;
    final baseTime = cur.expiresAt.isAfter(DateTime.now()) ? cur.expiresAt : DateTime.now();
    final newExpiry = baseTime.add(extension);
    final newTotal = newExpiry.difference(cur.createdAt);
    state = state.copyWith(
      activeShareSession: cur.copyWith(
        expiresAt: newExpiry,
        totalDuration: newTotal > cur.totalDuration ? newTotal : cur.totalDuration,
        status: ShareSessionStatus.active,
      ),
    );
  }

  void revokeSession() {
    state = state.copyWith(
      activeShareSession: state.activeShareSession.copyWith(
        status: ShareSessionStatus.revoked,
      ),
    );
  }

  void resetShareSession() {
    state = state.copyWith(
      activeShareSession: _createDefaultShareSession(),
    );
  }

  /// Simulate a doctor scanning the QR code and accessing the report
  void simulateDoctorAccess({
    String doctorName = 'Attending OPD Doctor',
    String room = 'OPD Consultation Desk',
  }) {
    final cur = state.activeShareSession;
    final scopes = <String>[];
    if (cur.shareSoapSummary) scopes.add('SOAP Summary');
    if (cur.shareChiefComplaints) scopes.add('Chief Complaints');
    if (cur.shareRecentVisits) scopes.add('OPD Visits');
    if (cur.shareLabReports) scopes.add('Lab Reports');
    if (cur.sharePrescriptions) scopes.add('Prescriptions');
    if (cur.shareUploadedDocuments) scopes.add('Uploaded Documents');
    final scopeSummary = scopes.isEmpty ? 'No clinical sections' : scopes.join(', ');

    final newLog = AccessLogEntry(
      doctorName: doctorName,
      departmentOrRoom: room,
      accessedAt: DateTime.now(),
      action: 'Unlocked: $scopeSummary',
    );

    state = state.copyWith(
      activeShareSession: cur.copyWith(
        status: ShareSessionStatus.accessed,
        accessLogs: [newLog, ...cur.accessLogs],
      ),
    );
  }

  // --- Initial Mock Data Factories ---
  static DoctorShareSession _createDefaultShareSession() {
    final pinNum = 1000 + Random().nextInt(9000);
    return DoctorShareSession(
      sessionId: 'SES-${DateTime.now().millisecondsSinceEpoch % 10000}-$pinNum',
      tokenNumber: 'Live Pass',
      patientName: 'Patient',
      accessPin: 'AV-$pinNum',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      status: ShareSessionStatus.active,
      totalDuration: const Duration(minutes: 15),
      shareSoapSummary: true,
      shareChiefComplaints: true,
      shareRecentVisits: true,
      shareLabReports: true,
      sharePrescriptions: true,
      shareUploadedDocuments: false,
      accessLogs: const [],
    );
  }

  static final List<OpdVisit> _initialVisits = [
    OpdVisit(
      id: 'OPD-1029',
      tokenNumber: 'Token #12',
      doctorName: 'Dr. Rajesh Sharma',
      specialty: 'MD, General Medicine',
      clinicOrHospital: 'MediAssist OPD Care · Room 4',
      visitDate: DateTime.now(),
      visitTime: '09:45 AM',
      status: OpdVisitStatus.inConsultation,
      chiefComplaints: const ['High fever with chills (3 days)', 'Persistent dry cough', 'Severe generalized body ache'],
      diagnosis: 'Acute Viral Syndrome with Upper Respiratory Infection',
      prescriptionsCount: 3,
      labReportsCount: 2,
      soapSummaryAvailable: true,
    ),
    OpdVisit(
      id: 'OPD-0982',
      tokenNumber: 'Token #04',
      doctorName: 'Dr. Priya Nair',
      specialty: 'MD, DM Cardiology',
      clinicOrHospital: 'Fortis Escorts Heart Center',
      visitDate: DateTime.now().subtract(const Duration(days: 14)),
      visitTime: '11:15 AM',
      status: OpdVisitStatus.completed,
      chiefComplaints: const ['Occasional chest tightness on brisk walking', 'Mild dizziness in the morning'],
      diagnosis: 'Stage 1 Essential Hypertension (Controlled)',
      prescriptionsCount: 2,
      labReportsCount: 1,
      soapSummaryAvailable: true,
    ),
    OpdVisit(
      id: 'OPD-0851',
      tokenNumber: 'Token #21',
      doctorName: 'Dr. Arvind Swamy',
      specialty: 'MS, Orthopaedics',
      clinicOrHospital: 'Apollo Specialty Hospital',
      visitDate: DateTime.now().subtract(const Duration(days: 45)),
      visitTime: '04:30 PM',
      status: OpdVisitStatus.completed,
      chiefComplaints: const ['Bilateral knee pain worsening on stairs', 'Morning joint stiffness < 15 mins'],
      diagnosis: 'Mild Degenerative Osteoarthritis of Knees',
      prescriptionsCount: 2,
      labReportsCount: 1,
      soapSummaryAvailable: true,
    ),
  ];

  static final List<LabReport> _initialLabs = [
    LabReport(
      id: 'LAB-5021',
      testName: 'Complete Blood Count (CBC)',
      testCategory: 'Hematology',
      labName: 'Dr. Lal PathLabs · Indiranagar',
      testDate: DateTime.now().subtract(const Duration(days: 1)),
      status: LabReportStatus.attentionNeeded,
      resultSummary: 'Elevated WBC count indicating mild acute bacterial/viral infection. Platelets normal.',
      doctorReferred: 'Dr. Rajesh Sharma',
      parameters: const [
        LabParameter(name: 'Hemoglobin (Hb)', value: '14.2', unit: 'g/dL', referenceRange: '13.0 - 17.0'),
        LabParameter(name: 'Total Leukocyte Count (TLC)', value: '11,800', unit: '/cumm', referenceRange: '4,000 - 11,000', isAbnormal: true),
        LabParameter(name: 'Platelet Count', value: '2.4', unit: 'lakh/cumm', referenceRange: '1.5 - 4.5'),
        LabParameter(name: 'Neutrophils', value: '78', unit: '%', referenceRange: '40 - 70', isAbnormal: true),
        LabParameter(name: 'Lymphocytes', value: '18', unit: '%', referenceRange: '20 - 40', isAbnormal: true),
      ],
    ),
    LabReport(
      id: 'LAB-4890',
      testName: 'Lipid Profile Comprehensive',
      testCategory: 'Biochemistry',
      labName: 'Thyrocare Technologies',
      testDate: DateTime.now().subtract(const Duration(days: 16)),
      status: LabReportStatus.normal,
      resultSummary: 'Total cholesterol within desirable limits. HDL levels optimal for cardiovascular health.',
      doctorReferred: 'Dr. Priya Nair',
      parameters: const [
        LabParameter(name: 'Total Cholesterol', value: '178', unit: 'mg/dL', referenceRange: '< 200'),
        LabParameter(name: 'HDL (Good Cholesterol)', value: '48', unit: 'mg/dL', referenceRange: '> 40'),
        LabParameter(name: 'LDL (Bad Cholesterol)', value: '106', unit: 'mg/dL', referenceRange: '< 100', isAbnormal: true),
        LabParameter(name: 'Triglycerides', value: '120', unit: 'mg/dL', referenceRange: '< 150'),
      ],
    ),
    LabReport(
      id: 'LAB-4102',
      testName: 'HbA1c & Fasting Blood Sugar',
      testCategory: 'Biochemistry',
      labName: 'Apollo Diagnostics Hub',
      testDate: DateTime.now().subtract(const Duration(days: 50)),
      status: LabReportStatus.normal,
      resultSummary: 'Average blood glucose corresponds to pre-diabetic monitoring target.',
      doctorReferred: 'Dr. Rajesh Sharma',
      parameters: const [
        LabParameter(name: 'HbA1c (Glycated Hb)', value: '5.8', unit: '%', referenceRange: '< 5.7'),
        LabParameter(name: 'Fasting Plasma Glucose', value: '98', unit: 'mg/dL', referenceRange: '70 - 100'),
      ],
    ),
  ];

  static final List<PrescriptionRecord> _initialPrescriptions = [
    PrescriptionRecord(
      id: 'RX-9081',
      doctorName: 'Dr. Rajesh Sharma',
      specialty: 'MD, General Medicine',
      clinicName: 'MediAssist OPD Care · Room 4',
      prescribedDate: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(days: 7)),
      diagnosis: 'Acute Viral Syndrome with Myalgia',
      doctorRegistrationNo: 'MCI-88421-DEL',
      isDigitallySigned: true,
      medications: const [
        MedicationItem(
          name: 'Paracetamol 650mg Tablet',
          dosage: '1 tablet (650mg)',
          frequency: '1-0-1 (After Meals)',
          duration: '5 days',
          instructions: 'Take SOS for high fever exceeding 100°F and generalized body ache.',
        ),
        MedicationItem(
          name: 'Pantoprazole 40mg Tablet',
          dosage: '1 tablet (40mg)',
          frequency: '1-0-0 (Empty Stomach)',
          duration: '5 days',
          instructions: 'Take 30 minutes before breakfast with a glass of water.',
        ),
        MedicationItem(
          name: 'Cetirizine 10mg Tablet',
          dosage: '1 tablet (10mg)',
          frequency: '0-0-1 (Bedtime)',
          duration: '3 days',
          instructions: 'Take at night if throat irritation or nasal congestion persists.',
        ),
      ],
    ),
    PrescriptionRecord(
      id: 'RX-8842',
      doctorName: 'Dr. Priya Nair',
      specialty: 'MD, DM Cardiology',
      clinicName: 'Fortis Escorts Heart Center',
      prescribedDate: DateTime.now().subtract(const Duration(days: 7)),
      validUntil: DateTime.now().add(const Duration(days: 23)),
      diagnosis: 'Stage 1 Essential Hypertension & Dyslipidemia',
      doctorRegistrationNo: 'MCI-64219-MAH',
      isDigitallySigned: true,
      medications: const [
        MedicationItem(
          name: 'Telmisartan 40mg Tablet',
          dosage: '1 tablet (40mg)',
          frequency: '1-0-0 (Morning)',
          duration: '30 days',
          instructions: 'Maintain daily morning intake. Track weekly blood pressure logs.',
        ),
        MedicationItem(
          name: 'Atorvastatin 10mg Tablet',
          dosage: '1 tablet (10mg)',
          frequency: '0-0-1 (Night)',
          duration: '30 days',
          instructions: 'Take after dinner. Repeat lipid profile after 4 weeks.',
        ),
      ],
    ),
  ];

  static final List<MedicalDocument> _initialDocuments = [
    MedicalDocument(
      id: 'DOC-901',
      title: 'Blood Test Report - Lal PathLabs',
      category: DocumentCategory.labReport,
      doctorOrLab: 'Dr. Lal PathLabs',
      hospitalOrClinic: 'Indiranagar Diagnostics',
      documentDate: DateTime.now().subtract(const Duration(days: 1)),
      uploadDate: DateTime.now().subtract(const Duration(hours: 18)),
      fileSize: '1.4 MB',
      fileType: 'PDF',
      tags: const ['#BloodTest', '#CBC', '#Hematology'],
      notes: 'CBC routine screening for ongoing fever and body ache.',
    ),
    MedicalDocument(
      id: 'DOC-877',
      title: 'Chest X-Ray Digital Scan',
      category: DocumentCategory.scanOrXray,
      doctorOrLab: 'Apollo Radiodiagnostics',
      hospitalOrClinic: 'Apollo Health City',
      documentDate: DateTime.now().subtract(const Duration(days: 35)),
      uploadDate: DateTime.now().subtract(const Duration(days: 34)),
      fileSize: '3.2 MB',
      fileType: 'JPG',
      tags: const ['#ChestScan', '#XRay', '#Lungs'],
      notes: 'High-resolution digital radiography PA view.',
    ),
    MedicalDocument(
      id: 'DOC-842',
      title: 'Discharge Summary - City Hospital',
      category: DocumentCategory.dischargeSummary,
      doctorOrLab: 'Dr. Arvind Swamy',
      hospitalOrClinic: 'City Hospital Inpatient Unit',
      documentDate: DateTime.now().subtract(const Duration(days: 90)),
      uploadDate: DateTime.now().subtract(const Duration(days: 88)),
      fileSize: '2.1 MB',
      fileType: 'PDF',
      tags: const ['#Discharge', '#HospitalSummary', '#Inpatient'],
      notes: 'Full discharge record including discharge medications.',
    ),
  ];
}

final medicalRecordsProvider = NotifierProvider<MedicalRecordsNotifier, MedicalRecordsState>(() {
  return MedicalRecordsNotifier();
});
