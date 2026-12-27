import 'dart:math';
import '../../../core/network/api_exception.dart';
import '../models/patient_share_model.dart';
import 'patient_share_remote_data_source.dart';

/// Test double implementing [PatientShareRemoteDataSource] for hermetic testing and offline mode.
class FakePatientShareRemoteDataSource implements PatientShareRemoteDataSource {
  final List<PatientShareDetailResponse> _shares = [];
  final Map<String, String> _tokens = {}; // shareId -> ephemeral qr_token

  ApiException? simulatedException;
  int createCallCount = 0;
  int listCallCount = 0;
  int detailCallCount = 0;
  int revokeCallCount = 0;

  FakePatientShareRemoteDataSource({List<PatientShareDetailResponse>? initialShares}) {
    if (initialShares != null) {
      _shares.addAll(initialShares);
    } else {
      _seedDefaultShares();
    }
  }

  void _seedDefaultShares() {
    final now = DateTime.now();
    final defaultShare = PatientShareDetailResponse(
      id: 'share-00000000-0000-0000-0000-000000000001',
      patientId: 'patient-test-uid-1',
      doctorId: '00000000-0000-0000-0000-000000000001',
      shareScope: ShareScopes.fullSummary,
      status: ShareStatuses.active,
      expiresAt: now.add(const Duration(minutes: 15)),
      hasPin: false,
      createdAt: now,
      allowedCategories: const ['all'],
    );
    _shares.add(defaultShare);
    _tokens[defaultShare.id] = 'mock_qr_token_default_active_12345';
  }

  void addShare(PatientShareDetailResponse share, {String? qrToken}) {
    _shares.removeWhere((s) => s.id == share.id);
    _shares.add(share);
    if (qrToken != null) {
      _tokens[share.id] = qrToken;
    }
  }

  void clear() {
    _shares.clear();
    _tokens.clear();
    createCallCount = 0;
    listCallCount = 0;
    detailCallCount = 0;
    revokeCallCount = 0;
    simulatedException = null;
  }

  @override
  Future<PatientShareCreateResponse> createShare(PatientShareCreateRequest request) async {
    createCallCount++;
    if (simulatedException != null) {
      throw simulatedException!;
    }

    final id = 'share-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1000)}';
    final now = DateTime.now();
    // Supersede any previously active grant so only one grant is active at a time
    for (var i = 0; i < _shares.length; i++) {
      final old = _shares[i];
      if (old.status == ShareStatuses.active) {
        _shares[i] = PatientShareDetailResponse(
          id: old.id,
          patientId: old.patientId,
          doctorId: old.doctorId,
          shareScope: old.shareScope,
          status: ShareStatuses.revoked,
          expiresAt: old.expiresAt,
          sessionValidUntil: old.sessionValidUntil,
          redeemedAt: old.redeemedAt,
          revokedAt: now,
          hasPin: old.hasPin,
          createdAt: old.createdAt,
          allowedCategories: old.allowedCategories,
          targetConsultationId: old.targetConsultationId,
        );
      }
    }
    final expiresAt = now.add(const Duration(minutes: 15));
    final qrToken = 'ephemeral_qr_token_${Random().nextInt(999999999)}';

    final detail = PatientShareDetailResponse(
      id: id,
      patientId: 'patient-test-uid-1',
      doctorId: request.doctorId,
      shareScope: request.shareScope,
      status: ShareStatuses.active,
      expiresAt: expiresAt,
      hasPin: request.pin != null && request.pin!.isNotEmpty,
      createdAt: now,
      allowedCategories: request.allowedCategories,
      targetConsultationId: request.targetConsultationId,
    );

    _shares.insert(0, detail);
    _tokens[id] = qrToken;

    return PatientShareCreateResponse(
      id: id,
      patientId: detail.patientId,
      doctorId: detail.doctorId,
      shareScope: detail.shareScope,
      allowedCategories: detail.allowedCategories ?? const ['all'],
      status: detail.status,
      expiresAt: detail.expiresAt,
      qrToken: qrToken,
      hasPin: detail.hasPin,
      createdAt: detail.createdAt,
    );
  }

  @override
  Future<List<PatientShareSummaryResponse>> listShares() async {
    listCallCount++;
    if (simulatedException != null) {
      throw simulatedException!;
    }

    return _shares.map((s) => PatientShareSummaryResponse(
      id: s.id,
      patientId: s.patientId,
      doctorId: s.doctorId,
      shareScope: s.shareScope,
      status: s.status,
      expiresAt: s.expiresAt,
      sessionValidUntil: s.sessionValidUntil,
      redeemedAt: s.redeemedAt,
      revokedAt: s.revokedAt,
      hasPin: s.hasPin,
      createdAt: s.createdAt,
    )).toList();
  }

  @override
  Future<PatientShareDetailResponse> getShareDetail(String shareId) async {
    detailCallCount++;
    if (simulatedException != null) {
      throw simulatedException!;
    }

    final index = _shares.indexWhere((s) => s.id == shareId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SHARE_NOT_FOUND',
        message: 'Record share not found or does not belong to the authenticated patient.',
      );
    }
    return _shares[index];
  }

  @override
  Future<PatientShareRevokeResponse> revokeShare(String shareId) async {
    revokeCallCount++;
    if (simulatedException != null) {
      throw simulatedException!;
    }

    final index = _shares.indexWhere((s) => s.id == shareId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        errorCode: 'SHARE_NOT_FOUND',
        message: 'Record share not found or does not belong to the authenticated patient.',
      );
    }

    final old = _shares[index];
    final now = DateTime.now();
    final updated = PatientShareDetailResponse(
      id: old.id,
      patientId: old.patientId,
      doctorId: old.doctorId,
      shareScope: old.shareScope,
      status: ShareStatuses.revoked,
      expiresAt: old.expiresAt,
      sessionValidUntil: old.sessionValidUntil,
      redeemedAt: old.redeemedAt,
      revokedAt: now,
      hasPin: old.hasPin,
      createdAt: old.createdAt,
      allowedCategories: old.allowedCategories,
      targetConsultationId: old.targetConsultationId,
    );
    _shares[index] = updated;

    return PatientShareRevokeResponse(
      shareId: shareId,
      status: ShareStatuses.revoked,
      revokedAt: now,
      message: 'Share grant and associated access sessions successfully revoked.',
    );
  }
}
