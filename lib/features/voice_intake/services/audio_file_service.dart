import 'dart:typed_data';

import 'package:arogyavani/core/network/api_exception.dart';

/// Service enforcing backend audio limits and format validation before upload,
/// and providing test audio generators.
class AudioFileService {
  AudioFileService._();

  /// Maximum permitted voice recording upload size in bytes (25 MB).
  static const int maxVoiceUploadBytes = 25 * 1024 * 1024; // 26,214,400 bytes

  /// Supported audio format specifications matching backend audio validation.
  static const Map<String, Set<String>> supportedFormats = {
    '.wav': {'audio/wav', 'audio/x-wav', 'audio/wave'},
    '.mp3': {'audio/mpeg', 'audio/mp3', 'audio/mpeg3', 'audio/x-mpeg-3'},
    '.m4a': {'audio/m4a', 'audio/mp4', 'audio/x-m4a', 'audio/aac'},
    '.webm': {'audio/webm', 'video/webm'},
    '.ogg': {'audio/ogg', 'application/ogg'},
  };

  /// Validates audio file bytes, size limits, format extension, MIME type,
  /// and binary magic byte signature before initiating upload to FastAPI backend.
  ///
  /// Throws [ApiException] matching backend error codes if validation fails.
  static void validatePreUpload({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) {
    // 1. Enforce size limits
    if (bytes.isEmpty) {
      throw const ApiException(
        statusCode: 400,
        errorCode: 'EMPTY_FILE',
        message: 'Uploaded audio file is empty (0 bytes).',
      );
    }

    if (bytes.length > maxVoiceUploadBytes) {
      final mb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);
      throw ApiException(
        statusCode: 413,
        errorCode: 'FILE_TOO_LARGE',
        message: 'Audio file size ($mb MB) exceeds maximum permitted limit of 25 MB.',
      );
    }

    // 2. Extract and check extension
    final ext = _extractExtension(filename);
    if (!supportedFormats.containsKey(ext)) {
      throw ApiException(
        statusCode: 400,
        errorCode: 'UNSUPPORTED_AUDIO_FORMAT',
        message: "Audio file extension '$ext' is not supported. Allowed: WAV (.wav), MP3 (.mp3), M4A (.m4a), WebM (.webm), Ogg (.ogg).",
      );
    }

    // 3. Validate declared MIME type
    final allowedMimes = supportedFormats[ext]!;
    final normalizedMime = mimeType.toLowerCase().split(';')[0].trim();
    if (!allowedMimes.contains(normalizedMime)) {
      throw ApiException(
        statusCode: 400,
        errorCode: 'MIME_TYPE_MISMATCH',
        message: "Provided MIME type '$mimeType' does not match audio extension '$ext'. Expected one of: ${allowedMimes.toList()}.",
      );
    }

    // 4. Validate magic byte file signature
    if (!_verifyMagicSignature(ext, bytes)) {
      throw ApiException(
        statusCode: 400,
        errorCode: 'INVALID_AUDIO_SIGNATURE',
        message: "Audio file content does not match expected ${ext.toUpperCase()} magic byte signature. File may be corrupted or spoofed.",
      );
    }
  }

  /// Resolves the canonical MIME type for a given filename based on its extension.
  static String resolveMimeType(String filename) {
    final ext = _extractExtension(filename);
    final mimeSet = supportedFormats[ext];
    if (mimeSet != null && mimeSet.isNotEmpty) {
      return mimeSet.first;
    }
    return 'application/octet-stream';
  }

  static String _extractExtension(String filename) {
    final idx = filename.lastIndexOf('.');
    if (idx == -1) return '';
    return filename.substring(idx).toLowerCase();
  }

  static bool _verifyMagicSignature(String ext, Uint8List bytes) {
    if (bytes.length < 4) return false;

    if (ext == '.wav') {
      // 'RIFF' header at 0 and 'WAVE' at 8
      if (bytes.length < 12) return false;
      return bytes[0] == 0x52 && // R
          bytes[1] == 0x49 && // I
          bytes[2] == 0x46 && // F
          bytes[3] == 0x46 && // F
          bytes[8] == 0x57 && // W
          bytes[9] == 0x41 && // A
          bytes[10] == 0x56 && // V
          bytes[11] == 0x45; // E
    }

    if (ext == '.mp3') {
      // 'ID3' metadata tag or MPEG frame sync (0xFFE or 0xFFF)
      if (bytes.length >= 3 && bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33) {
        return true;
      }
      return bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
    }

    if (ext == '.m4a') {
      // ISO Base Media File Format: bytes 4-7 are 'ftyp'
      if (bytes.length < 8) return false;
      return bytes[4] == 0x66 && // f
          bytes[5] == 0x74 && // t
          bytes[6] == 0x79 && // y
          bytes[7] == 0x70; // p
    }

    if (ext == '.webm') {
      // EBML header 0x1A45DFA3
      return bytes[0] == 0x1A && bytes[1] == 0x45 && bytes[2] == 0xDF && bytes[3] == 0xA3;
    }

    if (ext == '.ogg') {
      // 'OggS'
      return bytes[0] == 0x4F && // O
          bytes[1] == 0x67 && // g
          bytes[2] == 0x67 && // g
          bytes[3] == 0x53; // S
    }

    return false;
  }

  /// Creates a synthetic WAV audio sample with standard 44-byte RIFF/WAVE header.
  static Uint8List createSampleWavBytes({int length = 2048}) {
    final targetLength = length < 44 ? 44 : length;
    final bytes = Uint8List(targetLength);
    final dataSize = targetLength - 44;
    final fileSize = targetLength - 8;

    // RIFF chunk descriptor
    bytes[0] = 0x52; // 'R'
    bytes[1] = 0x49; // 'I'
    bytes[2] = 0x46; // 'F'
    bytes[3] = 0x46; // 'F'
    bytes[4] = (fileSize & 0xFF);
    bytes[5] = ((fileSize >> 8) & 0xFF);
    bytes[6] = ((fileSize >> 16) & 0xFF);
    bytes[7] = ((fileSize >> 24) & 0xFF);
    bytes[8] = 0x57; // 'W'
    bytes[9] = 0x41; // 'A'
    bytes[10] = 0x56; // 'V'
    bytes[11] = 0x45; // 'E'

    // fmt sub-chunk
    bytes[12] = 0x66; // 'f'
    bytes[13] = 0x6D; // 'm'
    bytes[14] = 0x74; // 't'
    bytes[15] = 0x20; // ' '
    bytes[16] = 16; // SubChunk1Size (16 for PCM)
    bytes[17] = 0;
    bytes[18] = 0;
    bytes[19] = 0;
    bytes[20] = 1; // AudioFormat (1 = PCM)
    bytes[21] = 0;
    bytes[22] = 1; // NumChannels (1 = Mono)
    bytes[23] = 0;
    // SampleRate: 16000 Hz
    bytes[24] = 0x80;
    bytes[25] = 0x3E;
    bytes[26] = 0;
    bytes[27] = 0;
    // ByteRate: 16000 * 2 = 32000
    bytes[28] = 0x00;
    bytes[29] = 0x7D;
    bytes[30] = 0;
    bytes[31] = 0;
    bytes[32] = 2; // BlockAlign (2 bytes)
    bytes[33] = 0;
    bytes[34] = 16; // BitsPerSample (16 bits)
    bytes[35] = 0;

    // data sub-chunk
    bytes[36] = 0x64; // 'd'
    bytes[37] = 0x61; // 'a'
    bytes[38] = 0x74; // 't'
    bytes[39] = 0x61; // 'a'
    bytes[40] = (dataSize & 0xFF);
    bytes[41] = ((dataSize >> 8) & 0xFF);
    bytes[42] = ((dataSize >> 16) & 0xFF);
    bytes[43] = ((dataSize >> 24) & 0xFF);

    // Simulated PCM audio wave data
    for (int i = 44; i < targetLength; i++) {
      bytes[i] = ((i * 7) % 256);
    }

    return bytes;
  }

  /// Creates a synthetic M4A audio sample with valid 'ftyp' atom.
  static Uint8List createSampleM4aBytes({int length = 2048}) {
    final targetLength = length < 32 ? 32 : length;
    final bytes = Uint8List(targetLength);

    // Box size (32 bytes)
    bytes[0] = 0x00;
    bytes[1] = 0x00;
    bytes[2] = 0x00;
    bytes[3] = 0x20;
    // Box type 'ftyp'
    bytes[4] = 0x66; // 'f'
    bytes[5] = 0x74; // 't'
    bytes[6] = 0x79; // 'y'
    bytes[7] = 0x70; // 'p'
    // Major brand 'M4A '
    bytes[8] = 0x4D;
    bytes[9] = 0x34;
    bytes[10] = 0x41;
    bytes[11] = 0x20;
    // Minor version
    bytes[12] = 0x00;
    bytes[13] = 0x00;
    bytes[14] = 0x02;
    bytes[15] = 0x00;
    // Compatible brands 'isom', 'iso2'
    bytes[16] = 0x69;
    bytes[17] = 0x73;
    bytes[18] = 0x6F;
    bytes[19] = 0x6D;

    for (int i = 20; i < targetLength; i++) {
      bytes[i] = ((i * 11) % 256);
    }
    return bytes;
  }

  /// Creates a synthetic MP3 audio sample with ID3v2 tag.
  static Uint8List createSampleMp3Bytes({int length = 2048}) {
    final targetLength = length < 16 ? 16 : length;
    final bytes = Uint8List(targetLength);
    bytes[0] = 0x49; // 'I'
    bytes[1] = 0x44; // 'D'
    bytes[2] = 0x33; // '3'
    bytes[3] = 0x03; // Version 2.3
    bytes[4] = 0x00;
    bytes[5] = 0x00;
    for (int i = 6; i < targetLength; i++) {
      bytes[i] = ((i * 13) % 256);
    }
    return bytes;
  }

  /// Creates a synthetic WebM audio sample with EBML header.
  static Uint8List createSampleWebmBytes({int length = 2048}) {
    final targetLength = length < 16 ? 16 : length;
    final bytes = Uint8List(targetLength);
    bytes[0] = 0x1A;
    bytes[1] = 0x45;
    bytes[2] = 0xDF;
    bytes[3] = 0xA3;
    for (int i = 4; i < targetLength; i++) {
      bytes[i] = ((i * 17) % 256);
    }
    return bytes;
  }

  /// Creates a synthetic Ogg audio sample with 'OggS' header.
  static Uint8List createSampleOggBytes({int length = 2048}) {
    final targetLength = length < 16 ? 16 : length;
    final bytes = Uint8List(targetLength);
    bytes[0] = 0x4F; // 'O'
    bytes[1] = 0x67; // 'g'
    bytes[2] = 0x67; // 'g'
    bytes[3] = 0x53; // 'S'
    for (int i = 4; i < targetLength; i++) {
      bytes[i] = ((i * 19) % 256);
    }
    return bytes;
  }
}
