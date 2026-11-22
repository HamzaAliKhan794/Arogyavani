import 'dart:typed_data';

import '../services/audio_recording_service.dart';
import 'voice_recording_model.dart';

enum IntakeRecordingStatus {
  initial,
  recording,
  paused,
  captured,
  playing,
  uploading,
  uploaded,
  error;

  bool get isInitial => this == IntakeRecordingStatus.initial;
  bool get isRecording => this == IntakeRecordingStatus.recording;
  bool get isPaused => this == IntakeRecordingStatus.paused;
  bool get isCaptured => this == IntakeRecordingStatus.captured;
  bool get isPlaying => this == IntakeRecordingStatus.playing;
  bool get isUploading => this == IntakeRecordingStatus.uploading;
  bool get isUploaded => this == IntakeRecordingStatus.uploaded;
  bool get isError => this == IntakeRecordingStatus.error;
}

class VoiceIntakeState {
  final IntakeRecordingStatus status;
  final Duration elapsedDuration;
  final Duration playbackPosition;
  final List<double> amplitudes;
  final String? errorMessage;
  final String? capturedAudioSample;
  final String? localAudioPath;
  final Uint8List? localAudioBytes;
  final String audioMimeType;
  final String audioFilename;
  final MicPermissionStatus permissionStatus;
  final bool isUploading;
  final double? uploadProgress;
  final String? uploadError;
  final VoiceRecordingModel? lastUploadedRecording;
  final VoiceTranscriptModel? transcript;
  final bool isLoadingTranscript;
  final String? transcriptError;
  final bool isRetrying;
  final String? retryMessage;
  final bool isMock;
  final String? spokenWords;

  const VoiceIntakeState({
    this.status = IntakeRecordingStatus.initial,
    this.elapsedDuration = Duration.zero,
    this.playbackPosition = Duration.zero,
    this.amplitudes = const [],
    this.errorMessage,
    this.capturedAudioSample,
    this.localAudioPath,
    this.localAudioBytes,
    this.audioMimeType = 'audio/m4a',
    this.audioFilename = 'intake_recording.m4a',
    this.permissionStatus = MicPermissionStatus.undetermined,
    this.isUploading = false,
    this.uploadProgress,
    this.uploadError,
    this.lastUploadedRecording,
    this.transcript,
    this.isLoadingTranscript = false,
    this.transcriptError,
    this.isRetrying = false,
    this.retryMessage,
    this.isMock = false,
    this.spokenWords,
  });

  String get formattedTimer {
    final minutes = elapsedDuration.inMinutes.toString().padLeft(2, '0');
    final seconds = (elapsedDuration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  VoiceIntakeState copyWith({
    IntakeRecordingStatus? status,
    Duration? elapsedDuration,
    Duration? playbackPosition,
    List<double>? amplitudes,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? capturedAudioSample,
    String? localAudioPath,
    Uint8List? localAudioBytes,
    String? audioMimeType,
    String? audioFilename,
    MicPermissionStatus? permissionStatus,
    bool? isUploading,
    double? uploadProgress,
    bool clearUploadProgress = false,
    String? uploadError,
    bool clearUploadError = false,
    VoiceRecordingModel? lastUploadedRecording,
    VoiceTranscriptModel? transcript,
    bool? isLoadingTranscript,
    String? transcriptError,
    bool clearTranscriptError = false,
    bool? isRetrying,
    String? retryMessage,
    bool? isMock,
    String? spokenWords,
  }) {
    return VoiceIntakeState(
      status: status ?? this.status,
      elapsedDuration: elapsedDuration ?? this.elapsedDuration,
      playbackPosition: playbackPosition ?? this.playbackPosition,
      amplitudes: amplitudes ?? this.amplitudes,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      capturedAudioSample: capturedAudioSample ?? this.capturedAudioSample,
      localAudioPath: localAudioPath ?? this.localAudioPath,
      localAudioBytes: localAudioBytes ?? this.localAudioBytes,
      audioMimeType: audioMimeType ?? this.audioMimeType,
      audioFilename: audioFilename ?? this.audioFilename,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: clearUploadProgress ? null : (uploadProgress ?? this.uploadProgress),
      uploadError: clearUploadError ? null : (uploadError ?? this.uploadError),
      lastUploadedRecording: lastUploadedRecording ?? this.lastUploadedRecording,
      transcript: transcript ?? this.transcript,
      isLoadingTranscript: isLoadingTranscript ?? this.isLoadingTranscript,
      transcriptError: clearTranscriptError ? null : (transcriptError ?? this.transcriptError),
      isRetrying: isRetrying ?? this.isRetrying,
      retryMessage: retryMessage ?? this.retryMessage,
      isMock: isMock ?? this.isMock,
      spokenWords: spokenWords ?? this.spokenWords,
    );
  }
}
