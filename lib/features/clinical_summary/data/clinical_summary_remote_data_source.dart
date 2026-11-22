import '../models/clinical_summary_model.dart';

/// Contract for patient clinical summary operations against the FastAPI backend.
abstract class ClinicalSummaryRemoteDataSource {
  /// Requests generation of a patient clinical summary from confirmed medical records.
  Future<ClinicalSummaryResponse> generateClinicalSummary({
    String? consultationId,
    String? voiceRecordingId,
  });

  /// Lists paginated clinical summaries owned by the authenticated patient.
  Future<ClinicalSummaryListResponse> listClinicalSummaries({
    int skip = 0,
    int limit = 50,
  });

  /// Retrieves structured details of a single clinical summary by ID.
  Future<ClinicalSummaryResponse> getClinicalSummary(String summaryId);

  /// Amends a draft clinical summary, producing a new revision linked to the previous summary.
  Future<ClinicalSummaryResponse> updateClinicalSummary(
    String summaryId,
    ClinicalSummaryUpdate update,
  );

  /// Explicitly confirms a clinical summary, finalizing its state.
  Future<ClinicalSummaryConfirmResponse> confirmClinicalSummary(String summaryId);
}
