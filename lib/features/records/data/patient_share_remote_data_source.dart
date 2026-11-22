import '../models/patient_share_model.dart';

/// Abstract contract for Patient QR Sharing remote data source.
abstract class PatientShareRemoteDataSource {
  /// POST /api/v1/patient/shares
  /// Initiates a QR record share grant and returns the ephemeral raw plaintext qr_token.
  Future<PatientShareCreateResponse> createShare(PatientShareCreateRequest request);

  /// GET /api/v1/patient/shares
  /// Lists all active, redeemed, expired, and revoked shares owned by the authenticated patient.
  Future<List<PatientShareSummaryResponse>> listShares();

  /// GET /api/v1/patient/shares/{shareId}
  /// Retrieves detailed information for a specific record share.
  Future<PatientShareDetailResponse> getShareDetail(String shareId);

  /// POST /api/v1/patient/shares/{shareId}/revoke
  /// Immediately revokes the specified share grant and invalidates doctor access sessions.
  Future<PatientShareRevokeResponse> revokeShare(String shareId);
}
