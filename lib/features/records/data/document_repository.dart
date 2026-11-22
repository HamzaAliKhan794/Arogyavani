import 'dart:typed_data';

import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import '../models/api_document_model.dart';
import 'document_remote_data_source.dart';

/// Repository coordinating patient medical document data operations,
/// providing transparent 401 session refresh retries.
class DocumentRepository {
  final DocumentRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  DocumentRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        // Attempt silent session restoration / refresh
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          // Retry the operation once with the refreshed credentials
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Uploads a medical document binary with metadata.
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
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.uploadDocument(
        fileBytes: fileBytes,
        filename: filename,
        mimeType: mimeType,
        category: category,
        title: title,
        documentDate: documentDate,
        issuingFacilityOrDoctor: issuingFacilityOrDoctor,
        consultationId: consultationId,
        onProgress: onProgress,
      ),
    );
  }

  /// Retrieves a paginated list of documents owned by the patient.
  Future<ApiMedicalDocumentList> listDocuments({
    String? category,
    int skip = 0,
    int limit = 50,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.listDocuments(
        category: category,
        skip: skip,
        limit: limit,
      ),
    );
  }

  /// Retrieves metadata for a specific document.
  Future<ApiMedicalDocument> getDocument(String documentId) {
    return _executeWithRefresh(() => remoteDataSource.getDocument(documentId));
  }

  /// Generates a time-bounded cryptographic signed URL to download private file.
  Future<ApiMedicalDocumentDownload> getDownloadUrl(String documentId) {
    return _executeWithRefresh(() => remoteDataSource.getDownloadUrl(documentId));
  }

  /// Permanently deletes a medical document from database and private storage.
  Future<ApiMedicalDocumentDelete> deleteDocument(String documentId) {
    return _executeWithRefresh(() => remoteDataSource.deleteDocument(documentId));
  }
}
