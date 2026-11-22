import 'dart:typed_data';

import 'package:arogyavani/core/network/api_exception.dart';
import '../models/api_document_model.dart';
import 'document_remote_data_source.dart';

/// Testable in-memory fake implementation of [DocumentRemoteDataSource].
class FakeDocumentRemoteDataSource implements DocumentRemoteDataSource {
  bool shouldFailUpload;
  bool shouldFailList;
  bool shouldFailGet;
  bool shouldFailDownload;
  bool shouldFailDelete;
  bool shouldThrow401;
  bool shouldThrow403;

  final List<ApiMedicalDocument> _documents = [];

  FakeDocumentRemoteDataSource({
    this.shouldFailUpload = false,
    this.shouldFailList = false,
    this.shouldFailGet = false,
    this.shouldFailDownload = false,
    this.shouldFailDelete = false,
    this.shouldThrow401 = false,
    this.shouldThrow403 = false,
    List<ApiMedicalDocument>? initialDocuments,
  }) {
    if (initialDocuments != null) {
      _documents.addAll(initialDocuments);
    } else {
      _documents.addAll(_createDefaultDocuments());
    }
  }

  List<ApiMedicalDocument> get currentDocuments => List.unmodifiable(_documents);

  static List<ApiMedicalDocument> _createDefaultDocuments() {
    return [
      ApiMedicalDocument(
        id: 'doc-00000000-0000-0000-0000-000000000001',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        documentCategory: ApiDocumentCategories.labReport,
        title: 'Thyroid Function Test (TFT)',
        originalFilename: 'Thyroid_Profile_Report.pdf',
        fileSizeBytes: 1887436,
        mimeType: ApiDocumentMimeTypes.pdf,
        documentDate: DateTime(2025, 1, 15),
        issuingFacilityOrDoctor: 'Dr. Lal PathLabs',
        ocrStatus: 'completed',
        createdAt: DateTime(2025, 1, 15, 10, 30),
      ),
      ApiMedicalDocument(
        id: 'doc-00000000-0000-0000-0000-000000000002',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        documentCategory: ApiDocumentCategories.prescription,
        title: 'Prescription Slip - Apollo Clinic',
        originalFilename: 'Camera_Prescription_Scan_01.jpg',
        fileSizeBytes: 2516582,
        mimeType: ApiDocumentMimeTypes.jpeg,
        documentDate: DateTime(2025, 2, 10),
        issuingFacilityOrDoctor: 'Dr. Rajesh Sharma, MD',
        ocrStatus: 'completed',
        createdAt: DateTime(2025, 2, 10, 14, 20),
      ),
      ApiMedicalDocument(
        id: 'doc-00000000-0000-0000-0000-000000000003',
        patientId: 'pat-00000000-0000-0000-0000-000000000001',
        documentCategory: ApiDocumentCategories.radiologyScan,
        title: 'Knee Joint Diagnostic Scan',
        originalFilename: 'Knee_Joint_MRI_Scan.png',
        fileSizeBytes: 3250585,
        mimeType: ApiDocumentMimeTypes.png,
        documentDate: DateTime(2025, 3, 5),
        issuingFacilityOrDoctor: 'City Diagnostic Center',
        ocrStatus: 'completed',
        createdAt: DateTime(2025, 3, 5, 16, 45),
      ),
    ];
  }

  void _checkAuth() {
    if (shouldThrow401) {
      throw const ApiException(
        statusCode: 401,
        errorCode: 'TOKEN_EXPIRED',
        message: 'Authentication token has expired. Signature has expired.',
      );
    }
    if (shouldThrow403) {
      throw const ApiException(
        statusCode: 403,
        errorCode: 'FORBIDDEN',
        message: 'Forbidden: Insufficient permissions to access this document.',
      );
    }
  }

  @override
  Future<ApiMedicalDocument> uploadDocument({
    required Uint8List fileBytes,
    required String filename,
    required String mimeType,
    required String category,
    String? title,
    DateTime? documentDate,
    String? issuingFacilityOrDoctor,
    String? consultationId,
    void Function(int sent, int total)? onProgress,
  }) async {
    _checkAuth();

    if (shouldFailUpload) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'UPLOAD_FAILED',
        message: 'Internal error while uploading document to storage.',
      );
    }

    if (fileBytes.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'EMPTY_FILE',
        message: 'Uploaded file is empty (0 bytes).',
      );
    }

    if (fileBytes.length > 10 * 1024 * 1024) {
      throw const ApiException(
        statusCode: 413,
        errorCode: 'FILE_TOO_LARGE',
        message: 'File size exceeds maximum permitted limit (10 MB).',
      );
    }

    // Simulate progress callback
    if (onProgress != null) {
      onProgress(fileBytes.length ~/ 2, fileBytes.length);
      onProgress(fileBytes.length, fileBytes.length);
    }

    final docId = 'doc-upload-${DateTime.now().millisecondsSinceEpoch}';
    final doc = ApiMedicalDocument(
      id: docId,
      patientId: 'pat-auth-current',
      consultationId: consultationId,
      documentCategory: category,
      title: (title != null && title.trim().isNotEmpty) ? title.trim() : filename,
      originalFilename: filename,
      fileSizeBytes: fileBytes.length,
      mimeType: mimeType,
      documentDate: documentDate ?? DateTime.now(),
      issuingFacilityOrDoctor: issuingFacilityOrDoctor,
      ocrStatus: 'unprocessed',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _documents.insert(0, doc);
    return doc;
  }

  @override
  Future<ApiMedicalDocumentList> listDocuments({
    String? category,
    int skip = 0,
    int limit = 50,
  }) async {
    _checkAuth();

    if (shouldFailList) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'LIST_FAILED',
        message: 'Internal server error while fetching patient documents.',
      );
    }

    var filtered = _documents;
    if (category != null && category.trim().isNotEmpty) {
      filtered = filtered.where((d) => d.documentCategory == category.trim()).toList();
    }

    final paged = filtered.skip(skip).take(limit).toList();
    return ApiMedicalDocumentList(
      items: paged,
      total: filtered.length,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<ApiMedicalDocument> getDocument(String documentId) async {
    _checkAuth();

    if (shouldFailGet) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'GET_FAILED',
        message: 'Internal server error while retrieving document metadata.',
      );
    }

    final match = _documents.where((d) => d.id == documentId).firstOrNull;
    if (match == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'DOCUMENT_NOT_FOUND',
        message: 'Document not found or does not belong to the authenticated patient.',
      );
    }

    return match;
  }

  @override
  Future<ApiMedicalDocumentDownload> getDownloadUrl(String documentId) async {
    _checkAuth();

    if (shouldFailDownload) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'DOWNLOAD_FAILED',
        message: 'Failed to generate signed download URL.',
      );
    }

    final match = _documents.where((d) => d.id == documentId).firstOrNull;
    if (match == null) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'DOCUMENT_NOT_FOUND',
        message: 'Document not found or does not belong to the authenticated patient.',
      );
    }

    return ApiMedicalDocumentDownload(
      documentId: match.id,
      title: match.title,
      originalFilename: match.originalFilename,
      mimeType: match.mimeType,
      downloadUrl: 'https://supabase.local/storage/v1/object/sign/medical-documents/${match.id}?token=mock-token',
      expiresInSeconds: 900,
      expiresAt: DateTime.now().add(const Duration(seconds: 900)),
    );
  }

  @override
  Future<ApiMedicalDocumentDelete> deleteDocument(String documentId) async {
    _checkAuth();

    if (shouldFailDelete) {
      throw const ApiException(
        statusCode: 500,
        errorCode: 'DELETE_FAILED',
        message: 'Failed to delete document from storage.',
      );
    }

    final idx = _documents.indexWhere((d) => d.id == documentId);
    if (idx == -1) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'DOCUMENT_NOT_FOUND',
        message: 'Document not found or does not belong to the authenticated patient.',
      );
    }

    _documents.removeAt(idx);
    return ApiMedicalDocumentDelete(
      status: 'success',
      message: 'Document deleted successfully',
      documentId: documentId,
    );
  }
}
