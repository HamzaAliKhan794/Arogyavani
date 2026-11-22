import 'dart:typed_data';
import 'package:dio/dio.dart';

import 'package:arogyavani/core/network/api_client.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import '../models/api_document_model.dart';
import 'document_remote_data_source.dart';

/// Real API implementation of [DocumentRemoteDataSource] connecting to FastAPI endpoints.
class ApiDocumentRemoteDataSource implements DocumentRemoteDataSource {
  final ApiClient apiClient;

  ApiDocumentRemoteDataSource({required this.apiClient});

  @override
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
  }) async {
    final dateStr = documentDate != null
        ? '${documentDate.year.toString().padLeft(4, '0')}-${documentDate.month.toString().padLeft(2, '0')}-${documentDate.day.toString().padLeft(2, '0')}'
        : null;

    final formMap = <String, dynamic>{
      'file': MultipartFile.fromBytes(
        fileBytes,
        filename: filename,
        contentType: DioMediaType.parse(mimeType),
      ),
      'document_category': category,
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      if (dateStr != null && dateStr.isNotEmpty) 'document_date': dateStr,
      if (issuingFacilityOrDoctor != null && issuingFacilityOrDoctor.trim().isNotEmpty)
        'issuing_facility_or_doctor': issuingFacilityOrDoctor.trim(),
      if (consultationId != null && consultationId.trim().isNotEmpty)
        'consultation_id': consultationId.trim(),
    };

    final formData = FormData.fromMap(formMap);

    final response = await apiClient.post(
      '/api/v1/patient/documents',
      data: formData,
      onSendProgress: onProgress,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ApiMedicalDocument.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected document upload response format received from backend.',
    );
  }

  @override
  Future<ApiMedicalDocumentList> listDocuments({
    String? category,
    int skip = 0,
    int limit = 50,
  }) async {
    final queryParams = <String, dynamic>{
      if (category != null && category.trim().isNotEmpty) 'category': category.trim(),
      'skip': skip,
      'limit': limit,
    };

    final response = await apiClient.get(
      '/api/v1/patient/documents',
      queryParameters: queryParams,
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ApiMedicalDocumentList.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected document listing response format received from backend.',
    );
  }

  @override
  Future<ApiMedicalDocument> getDocument(String documentId) async {
    final response = await apiClient.get('/api/v1/patient/documents/$documentId');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ApiMedicalDocument.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected document detail response format received from backend.',
    );
  }

  @override
  Future<ApiMedicalDocumentDownload> getDownloadUrl(String documentId) async {
    final response = await apiClient.get('/api/v1/patient/documents/$documentId/download');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ApiMedicalDocumentDownload.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected document download response format received from backend.',
    );
  }

  @override
  Future<ApiMedicalDocumentDelete> deleteDocument(String documentId) async {
    final response = await apiClient.delete('/api/v1/patient/documents/$documentId');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return ApiMedicalDocumentDelete.fromJson(data);
    }

    throw const ApiException(
      statusCode: 500,
      errorCode: 'INVALID_RESPONSE',
      message: 'Unexpected document deletion response format received from backend.',
    );
  }
}
