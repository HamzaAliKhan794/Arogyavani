import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';

import '../models/clinical_extraction_model.dart';
import 'clinical_extraction_remote_data_source.dart';

/// Repository coordinating patient clinical extraction operations,
/// providing transparent 401 session refresh retries and robust error handling.
class ClinicalExtractionRepository {
  final ClinicalExtractionRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  ClinicalExtractionRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      // 403 Forbidden must not trigger token refresh; rethrow directly
      if (e.isForbidden) {
        rethrow;
      }

      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        // Attempt silent session restoration / token refresh
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          // Retry the operation once with refreshed credentials
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Triggers AI clinical history extraction from a completed voice recording.
  Future<ClinicalExtractionResponse> extractClinicalHistory(
    String recordingId, {
    bool forceReextract = false,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.extractClinicalHistory(
        recordingId,
        forceReextract: forceReextract,
      ),
    );
  }

  /// Lists clinical extractions for the authenticated patient.
  Future<ClinicalExtractionListResponse> listClinicalExtractions({
    int skip = 0,
    int limit = 50,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.listClinicalExtractions(
        skip: skip,
        limit: limit,
      ),
    );
  }

  /// Retrieves structured extraction details by ID.
  Future<ClinicalExtractionResponse> getClinicalExtraction(String extractionId) {
    return _executeWithRefresh(
      () => remoteDataSource.getClinicalExtraction(extractionId),
    );
  }

  /// Updates draft clinical data and patient notes.
  Future<ClinicalExtractionResponse> updateClinicalExtraction(
    String extractionId, {
    ExtractedClinicalData? extractedData,
    String? patientNotes,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.updateClinicalExtraction(
        extractionId,
        extractedData: extractedData,
        patientNotes: patientNotes,
      ),
    );
  }

  /// Explicitly confirms the clinical extraction.
  Future<ClinicalExtractionConfirmResponse> confirmClinicalExtraction(String extractionId) {
    return _executeWithRefresh(
      () => remoteDataSource.confirmClinicalExtraction(extractionId),
    );
  }
}
