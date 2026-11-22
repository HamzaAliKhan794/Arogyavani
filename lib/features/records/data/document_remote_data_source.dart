import 'dart:typed_data';
import '../models/api_document_model.dart';

/// Contract for patient medical document operations against the backend API.
abstract class DocumentRemoteDataSource {
  /// Uploads a medical document binary with associated metadata.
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
  });

  /// Retrieves a paginated list of documents owned by the authenticated patient.
  Future<ApiMedicalDocumentList> listDocuments({
    String? category,
    int skip = 0,
    int limit = 50,
  });

  /// Retrieves metadata for a specific document owned by the patient.
  Future<ApiMedicalDocument> getDocument(String documentId);

  /// Generates a time-bounded cryptographic signed URL to download private file.
  Future<ApiMedicalDocumentDownload> getDownloadUrl(String documentId);

  /// Permanently deletes a medical document from database and private storage.
  Future<ApiMedicalDocumentDelete> deleteDocument(String documentId);
}
