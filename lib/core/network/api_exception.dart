import 'package:dio/dio.dart';

/// Standardized application-level exception for all MediAssist API operations.
///
/// Decodes the unified backend error envelope:
/// ```json
/// {
///   "code": "SPECIFIC_ERROR_CODE",
///   "message": "Human-readable description of the error.",
///   "status": 400,
///   "details": null
/// }
/// ```
class ApiException implements Exception {
  /// HTTP status code (e.g., 400, 401, 403, 404, 409, 422, 500), or null for network errors.
  final int? statusCode;

  /// Specific backend machine-readable error code (e.g., "TOKEN_EXPIRED", "SHARE_REVOKED").
  final String errorCode;

  /// Human-readable message suitable for display or logging.
  final String message;

  /// Optional extra structured error details or validation breakdown.
  final dynamic details;

  /// Correlation ID from the `X-Request-ID` header, if returned by the backend.
  final String? requestId;

  const ApiException({
    this.statusCode,
    required this.errorCode,
    required this.message,
    this.details,
    this.requestId,
  });

  /// Factory constructor to transform a [DioException] into an [ApiException].
  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    final requestId = response?.headers.value('x-request-id') ??
        response?.headers.value('X-Request-ID');

    if (response != null) {
      final statusCode = response.statusCode;
      final data = response.data;

      if (data is Map<String, dynamic>) {
        Map<String, dynamic>? detailMap;
        if (data['detail'] is Map<String, dynamic>) {
          detailMap = data['detail'] as Map<String, dynamic>;
        } else if (data['detail'] is Map) {
          detailMap = (data['detail'] as Map).cast<String, dynamic>();
        }

        final code = data['error_code']?.toString() ??
            detailMap?['error_code']?.toString() ??
            data['code']?.toString() ??
            detailMap?['code']?.toString() ??
            data['error']?.toString() ??
            'HTTP_$statusCode';
        final message = data['msg']?.toString() ??
            data['message']?.toString() ??
            detailMap?['message']?.toString() ??
            detailMap?['msg']?.toString() ??
            data['error_description']?.toString() ??
            data['detail']?.toString() ??
            _defaultMessageForStatus(statusCode);
        final details = data['details'] ?? detailMap?['details'];

        return ApiException(
          statusCode: statusCode,
          errorCode: code,
          message: message,
          details: details,
          requestId: requestId,
        );
      } else if (data is String && data.trim().isNotEmpty) {
        return ApiException(
          statusCode: statusCode,
          errorCode: 'HTTP_$statusCode',
          message: data,
          requestId: requestId,
        );
      } else {
        return ApiException(
          statusCode: statusCode,
          errorCode: 'HTTP_$statusCode',
          message: _defaultMessageForStatus(statusCode),
          requestId: requestId,
        );
      }
    }

    // Network / Transport / Client-side Dio errors
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return const ApiException(
          errorCode: 'CONNECTION_TIMEOUT',
          message:
              'Connection to server timed out. Ensure backend is running and network is active.',
        );
      case DioExceptionType.sendTimeout:
        return const ApiException(
          errorCode: 'SEND_TIMEOUT',
          message: 'Request transmission timed out. Please try again.',
        );
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          errorCode: 'RECEIVE_TIMEOUT',
          message: 'Server response timed out. The operation may still be processing.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          errorCode: 'BAD_CERTIFICATE',
          message: 'Secure connection rejected due to an untrusted certificate.',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          errorCode: 'REQUEST_CANCELLED',
          message: 'The network request was cancelled.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          errorCode: 'CONNECTION_ERROR',
          message:
              'Unable to connect to the backend server. Verify network connectivity and server host/port.',
        );
      case DioExceptionType.badResponse:
        return ApiException(
          statusCode: error.response?.statusCode,
          errorCode: 'BAD_RESPONSE',
          message: 'Received an invalid response from the server.',
          requestId: requestId,
        );
      case DioExceptionType.unknown:
      default:
        return ApiException(
          errorCode: 'UNKNOWN_NETWORK_ERROR',
          message: error.message ?? 'An unexpected network error occurred.',
        );
    }
  }

  /// Convenience categorization getters
  bool get isUnauthorized =>
      statusCode == 401 ||
      errorCode == 'MISSING_AUTHENTICATION_TOKEN' ||
      errorCode == 'TOKEN_EXPIRED' ||
      errorCode == 'token_expired' ||
      errorCode == 'invalid_jwt' ||
      errorCode == 'ALGORITHM_MISMATCH';

  bool get isOtpInvalidOrExpired =>
      errorCode == 'otp_expired' ||
      errorCode == 'invalid_grant' ||
      errorCode == 'INVALID_OTP' ||
      errorCode == 'EXPIRED_OTP';

  bool get isForbidden =>
      statusCode == 403 ||
      errorCode == 'DOCTOR_NOT_VERIFIED' ||
      errorCode == 'SHARE_REVOKED' ||
      errorCode == 'SHARE_EXPIRED';

  bool get isNotFound =>
      statusCode == 404 ||
      errorCode == 'PROFILE_NOT_FOUND' ||
      errorCode == 'SHARE_NOT_FOUND';

  bool get isConflict =>
      statusCode == 409 ||
      errorCode == 'SHARE_ALREADY_REDEEMED' ||
      errorCode == 'TRANSCRIPTION_NOT_READY' ||
      errorCode == 'EXTRACTION_ALREADY_CONFIRMED';

  bool get isValidationError =>
      statusCode == 422 || errorCode == 'INVALID_INPUT' || errorCode == 'UNPROCESSABLE_ENTITY';

  bool get isServerError => (statusCode ?? 0) >= 500;

  bool get isNetworkError =>
      statusCode == null ||
      errorCode == 'CONNECTION_ERROR' ||
      errorCode == 'CONNECTION_TIMEOUT' ||
      errorCode == 'UNKNOWN_NETWORK_ERROR';

  static String _defaultMessageForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request. Please verify the submitted data.';
      case 401:
        return 'Authentication required or session expired.';
      case 403:
        return 'Access denied. You do not have permission to perform this action.';
      case 404:
        return 'Requested resource was not found.';
      case 409:
        return 'Conflict detected. The operation could not be completed.';
      case 422:
        return 'Validation error. Please check payload fields.';
      case 500:
        return 'Internal server error. Please try again later.';
      case 502:
        return 'Bad gateway. An upstream service is currently unavailable.';
      case 503:
        return 'Service temporarily unavailable. Please retry shortly.';
      default:
        return 'An error occurred while communicating with the server.';
    }
  }

  @override
  String toString() {
    final statusStr = statusCode != null ? ' (HTTP $statusCode)' : '';
    final reqStr = requestId != null ? ' [Request-ID: $requestId]' : '';
    return 'ApiException$statusStr: [$errorCode] $message$reqStr';
  }
}
