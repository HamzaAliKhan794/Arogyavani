import 'dart:convert';
import 'dart:typed_data';

import '../models/api_document_model.dart';
import 'package:arogyavani/core/network/api_exception.dart';

/// Pre-upload file validation and selection service enforcing backend size and format limits.
class DocumentFileService {
  DocumentFileService._();

  /// Maximum permitted document upload size in bytes (10 MB).
  static const int maxDocumentUploadBytes = 10 * 1024 * 1024; // 10,485,760 bytes

  /// Permitted file extensions.
  static const Set<String> supportedExtensions = {'.pdf', '.jpg', '.jpeg', '.png'};

  /// Validates file size and format before initiating network upload.
  ///
  /// Throws [ApiException] if:
  /// - File bytes are empty.
  /// - File size exceeds 10 MB limit.
  /// - File extension or MIME type is unsupported.
  static void validatePreUpload({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) {
    if (bytes.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'EMPTY_FILE',
        message: 'The selected document is empty (0 bytes).',
      );
    }

    if (bytes.length > maxDocumentUploadBytes) {
      final sizeMb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);
      throw ApiException(
        statusCode: 413,
        errorCode: 'FILE_TOO_LARGE',
        message: 'File size ($sizeMb MB) exceeds the maximum permitted limit of 10 MB.',
      );
    }

    final ext = _extractExtension(filename);
    if (!supportedExtensions.contains(ext)) {
      throw ApiException(
        statusCode: 400,
        errorCode: 'UNSUPPORTED_DOCUMENT_FORMAT',
        message: 'Unsupported file extension "$ext". Allowed formats: PDF, JPG, JPEG, PNG.',
      );
    }

    if (!ApiDocumentMimeTypes.all.contains(mimeType.toLowerCase())) {
      throw ApiException(
        statusCode: 400,
        errorCode: 'INVALID_MIME_TYPE',
        message: 'Unsupported MIME type "$mimeType". Allowed: application/pdf, image/jpeg, image/png.',
      );
    }
  }

  static String _extractExtension(String filename) {
    final idx = filename.lastIndexOf('.');
    if (idx == -1) return '';
    return filename.substring(idx).toLowerCase();
  }

  /// Creates a valid synthetic sample document for test/demo mode.
  static SelectedDocumentFile createSampleFile({
    required String filename,
    required String mimeType,
    int? sizeBytes,
  }) {
    final bytes = _generateValidMagicBytes(filename, mimeType, sizeBytes ?? 1024 * 50);
    return SelectedDocumentFile(
      filename: filename,
      bytes: bytes,
      mimeType: mimeType,
    );
  }

  static Uint8List _generateValidMagicBytes(String filename, String mimeType, int length) {
    final header = <int>[];
    final lower = filename.toLowerCase();

    if (lower.endsWith('.pdf') || mimeType == ApiDocumentMimeTypes.pdf) {
      header.addAll(utf8.encode('%PDF-1.5\n%MediAssist Encrypted Document Record\n'));
    } else if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || mimeType == ApiDocumentMimeTypes.jpeg) {
      header.addAll([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01]);
    } else if (lower.endsWith('.png') || mimeType == ApiDocumentMimeTypes.png) {
      header.addAll([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    }

    final targetLength = length < header.length ? header.length + 128 : length;
    final result = Uint8List(targetLength);
    result.setRange(0, header.length, header);
    for (int i = header.length; i < targetLength; i++) {
      result[i] = (i % 256);
    }
    return result;
  }
}

/// Represents a locally selected file ready for validation and upload.
class SelectedDocumentFile {
  final String filename;
  final Uint8List bytes;
  final String mimeType;

  const SelectedDocumentFile({
    required this.filename,
    required this.bytes,
    required this.mimeType,
  });

  int get sizeBytes => bytes.length;

  String get fileType => ApiDocumentMimeTypes.getFileType(mimeType);

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
