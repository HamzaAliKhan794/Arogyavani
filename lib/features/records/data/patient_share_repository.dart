import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../models/patient_share_model.dart';
import 'patient_share_remote_data_source.dart';

/// Repository coordinating patient QR sharing, consent, and revocation operations,
/// providing transparent 401 session recovery and strict 403 handling.
class PatientShareRepository {
  final PatientShareRemoteDataSource remoteDataSource;
  final AuthRepository? authRepository;

  PatientShareRepository({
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

  /// Initiates a QR record share grant and returns ephemeral raw plaintext qr_token.
  Future<PatientShareCreateResponse> createShare(PatientShareCreateRequest request) {
    return _executeWithRefresh(() => remoteDataSource.createShare(request));
  }

  /// Lists all shares owned by the authenticated patient.
  Future<List<PatientShareSummaryResponse>> listShares() {
    return _executeWithRefresh(() => remoteDataSource.listShares());
  }

  /// Retrieves detailed information for a specific record share.
  Future<PatientShareDetailResponse> getShareDetail(String shareId) {
    return _executeWithRefresh(() => remoteDataSource.getShareDetail(shareId));
  }

  /// Immediately revokes the specified share grant and invalidates doctor access sessions.
  Future<PatientShareRevokeResponse> revokeShare(String shareId) {
    return _executeWithRefresh(() => remoteDataSource.revokeShare(shareId));
  }
}
