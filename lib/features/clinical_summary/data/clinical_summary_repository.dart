import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';

import '../models/clinical_summary_model.dart';
import 'clinical_summary_remote_data_source.dart';

/// Repository coordinating patient clinical summary data operations,
/// providing transparent 401 session refresh retries and strict error handling.
class ClinicalSummaryRepository {
  final ClinicalSummaryRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  ClinicalSummaryRepository({
    required this.remoteDataSource,
    this.authRepository,
  });

  Future<T> _executeWithRefresh<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ApiException catch (e) {
      // 403 Forbidden must NOT trigger token refresh retry; rethrow immediately
      if (e.isForbidden) {
        rethrow;
      }

      final authRepo = authRepository;
      if (e.isUnauthorized && authRepo != null) {
        final refreshedUser = await authRepo.restoreSession();
        if (refreshedUser != null) {
          return await operation();
        }
      }
      rethrow;
    }
  }

  /// Generates a patient clinical summary from confirmed medical records.
  Future<ClinicalSummaryResponse> generateClinicalSummary({
    String? consultationId,
    String? voiceRecordingId,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.generateClinicalSummary(
        consultationId: consultationId,
        voiceRecordingId: voiceRecordingId,
      ),
    );
  }

  /// Lists paginated clinical summaries owned by the patient.
  Future<ClinicalSummaryListResponse> listClinicalSummaries({
    int skip = 0,
    int limit = 50,
  }) {
    return _executeWithRefresh(
      () => remoteDataSource.listClinicalSummaries(
        skip: skip,
        limit: limit,
      ),
    );
  }

  /// Retrieves structured details of a clinical summary by ID.
  Future<ClinicalSummaryResponse> getClinicalSummary(String summaryId) {
    return _executeWithRefresh(
      () => remoteDataSource.getClinicalSummary(summaryId),
    );
  }

  /// Updates draft clinical summary fields, creating a new revision.
  Future<ClinicalSummaryResponse> updateClinicalSummary(
    String summaryId,
    ClinicalSummaryUpdate update,
  ) {
    return _executeWithRefresh(
      () => remoteDataSource.updateClinicalSummary(summaryId, update),
    );
  }

  /// Confirms a clinical summary, finalizing its state.
  Future<ClinicalSummaryConfirmResponse> confirmClinicalSummary(String summaryId) {
    return _executeWithRefresh(
      () => remoteDataSource.confirmClinicalSummary(summaryId),
    );
  }
}
