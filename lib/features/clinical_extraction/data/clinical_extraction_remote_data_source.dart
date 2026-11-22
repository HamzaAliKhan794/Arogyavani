import '../models/clinical_extraction_model.dart';

/// Contract for patient clinical extraction operations against the FastAPI backend.
abstract class ClinicalExtractionRemoteDataSource {
  /// Triggers AI clinical history extraction from a completed voice recording.
  Future<ClinicalExtractionResponse> extractClinicalHistory(
    String recordingId, {
    bool forceReextract = false,
  });

  /// Lists clinical extractions for the authenticated patient with pagination.
  Future<ClinicalExtractionListResponse> listClinicalExtractions({
    int skip = 0,
    int limit = 50,
  });

  /// Retrieves structured extraction details by extraction ID.
  Future<ClinicalExtractionResponse> getClinicalExtraction(String extractionId);

  /// Allows a patient to edit structured draft extraction data or add personal notes.
  Future<ClinicalExtractionResponse> updateClinicalExtraction(
    String extractionId, {
    ExtractedClinicalData? extractedData,
    String? patientNotes,
  });

  /// Explicitly confirms the clinical extraction and stages items into patient medical history.
  Future<ClinicalExtractionConfirmResponse> confirmClinicalExtraction(String extractionId);
}
