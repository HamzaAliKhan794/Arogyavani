import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'audio_file_service.dart';

/// Microphone permission status.
enum MicPermissionStatus {
  undetermined,
  granted,
  denied,
  permanentlyDenied;

  bool get isGranted => this == MicPermissionStatus.granted;
  bool get isDenied => this == MicPermissionStatus.denied;
  bool get isPermanentlyDenied => this == MicPermissionStatus.permanentlyDenied;
}

/// Abstract contract for audio recording and permission handling.
abstract class AudioRecordingService {
  /// Checks whether microphone permission is granted.
  Future<bool> hasPermission();

  /// Requests microphone permission and returns the resulting status.
  Future<MicPermissionStatus> requestPermission();

  /// Starts recording audio to the specified local file path.
  Future<void> startRecording({required String path});

  /// Pauses the current active recording session if supported.
  Future<void> pauseRecording();

  /// Resumes a paused recording session.
  Future<void> resumeRecording();

  /// Stops recording and returns the path to the recorded audio file.
  Future<String?> stopRecording();

  /// Cancels recording and discards the temporary file.
  Future<void> cancelRecording();

  /// Stream of normalized audio amplitudes (0.0 to 1.0) for visualizer.
  Stream<double> get amplitudeStream;

  /// Whether currently in recording state.
  Future<bool> isRecording();

  /// Whether currently in paused state.
  Future<bool> isPaused();

  /// Releases recording hardware resources.
  Future<void> dispose();
}

/// Production implementation of [AudioRecordingService] using the `record` package.
class RealAudioRecordingService implements AudioRecordingService {
  final AudioRecorder _recorder;
  StreamController<double>? _amplitudeController;
  Timer? _amplitudePollTimer;
  String? _currentRecordingPath;

  RealAudioRecordingService({AudioRecorder? customRecorder})
      : _recorder = customRecorder ?? AudioRecorder();

  @override
  Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<MicPermissionStatus> requestPermission() async {
    try {
      final granted = await _recorder.hasPermission();
      if (granted) return MicPermissionStatus.granted;
      return MicPermissionStatus.denied;
    } catch (_) {
      return MicPermissionStatus.denied;
    }
  }

  @override
  Future<void> startRecording({required String path}) async {
    final granted = await hasPermission();
    if (!granted) {
      throw StateError('Microphone permission is required to start recording.');
    }

    _currentRecordingPath = path;

    // Use 16kHz mono AAC-LC or WAV configuration (optimal for Whisper transcription)
    const config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      sampleRate: 16000,
      bitRate: 128000,
      numChannels: 1,
    );

    await _recorder.start(config, path: path);

    _amplitudeController?.close();
    _amplitudeController = StreamController<double>.broadcast();

    _amplitudePollTimer?.cancel();
    _amplitudePollTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      try {
        final amp = await _recorder.getAmplitude();
        // Convert dBFS (-160 to 0) to normalized value (0.0 to 1.0)
        final normalized = ((amp.current + 60.0) / 60.0).clamp(0.05, 1.0);
        if (_amplitudeController != null && !_amplitudeController!.isClosed) {
          _amplitudeController!.add(normalized);
        }
      } catch (_) {}
    });
  }

  @override
  Future<void> pauseRecording() async {
    _amplitudePollTimer?.cancel();
    await _recorder.pause();
  }

  @override
  Future<void> resumeRecording() async {
    await _recorder.resume();
    _startAmplitudePolling();
  }

  void _startAmplitudePolling() {
    _amplitudePollTimer?.cancel();
    _amplitudePollTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      try {
        final amp = await _recorder.getAmplitude();
        final normalized = ((amp.current + 60.0) / 60.0).clamp(0.05, 1.0);
        if (_amplitudeController != null && !_amplitudeController!.isClosed) {
          _amplitudeController!.add(normalized);
        }
      } catch (_) {}
    });
  }

  @override
  Future<String?> stopRecording() async {
    _amplitudePollTimer?.cancel();
    final path = await _recorder.stop();
    _currentRecordingPath = null;
    return path;
  }

  @override
  Future<void> cancelRecording() async {
    _amplitudePollTimer?.cancel();
    await _recorder.cancel();
    if (_currentRecordingPath != null) {
      try {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
      _currentRecordingPath = null;
    }
  }

  @override
  Stream<double> get amplitudeStream {
    return _amplitudeController?.stream ?? const Stream.empty();
  }

  @override
  Future<bool> isRecording() => _recorder.isRecording();

  @override
  Future<bool> isPaused() => _recorder.isPaused();

  @override
  Future<void> dispose() async {
    _amplitudePollTimer?.cancel();
    await _amplitudeController?.close();
    await _recorder.dispose();
  }
}

/// Testable fake implementation of [AudioRecordingService] for automated tests.
class FakeAudioRecordingService implements AudioRecordingService {
  MicPermissionStatus permissionStatus;
  bool shouldThrowOnStart;
  bool shouldThrowOnStop;
  bool isActivelyRecording = false;
  bool isActivelyPaused = false;
  String? activePath;
  final StreamController<double> _amplitudeController = StreamController<double>.broadcast();
  Timer? _amplitudeSimTimer;
  final Random _random = Random();

  FakeAudioRecordingService({
    this.permissionStatus = MicPermissionStatus.granted,
    this.shouldThrowOnStart = false,
    this.shouldThrowOnStop = false,
  });

  @override
  Future<bool> hasPermission() async => permissionStatus.isGranted;

  @override
  Future<MicPermissionStatus> requestPermission() async => permissionStatus;

  @override
  Future<void> startRecording({required String path}) async {
    if (!permissionStatus.isGranted) {
      throw StateError('Microphone permission is required to start recording.');
    }
    if (shouldThrowOnStart) {
      throw StateError('Hardware audio encoder initialization failed.');
    }
    if (isActivelyRecording) {
      throw StateError('A recording session is already active.');
    }

    activePath = path;
    isActivelyRecording = true;
    isActivelyPaused = false;

    _amplitudeSimTimer?.cancel();
    _amplitudeSimTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (isActivelyRecording && !isActivelyPaused) {
        final val = 0.2 + (_random.nextDouble() * 0.75);
        _amplitudeController.add(val);
      }
    });
  }

  @override
  Future<void> pauseRecording() async {
    if (!isActivelyRecording) return;
    isActivelyPaused = true;
  }

  @override
  Future<void> resumeRecording() async {
    if (!isActivelyRecording) return;
    isActivelyPaused = false;
  }

  @override
  Future<String?> stopRecording() async {
    _amplitudeSimTimer?.cancel();
    if (shouldThrowOnStop) {
      throw StateError('Failed to finalize audio recording file.');
    }

    final path = activePath;
    isActivelyRecording = false;
    isActivelyPaused = false;
    activePath = null;

    // In a test environment, if a file path is provided, synthesize test audio
    if (path != null && !kIsWeb) {
      try {
        final file = File(path);
        if (!await file.exists()) {
          final sampleBytes = AudioFileService.createSampleM4aBytes();
          await file.writeAsBytes(sampleBytes);
        }
      } catch (_) {}
    }

    return path ?? 'simulated_test_recording.m4a';
  }

  @override
  Future<void> cancelRecording() async {
    _amplitudeSimTimer?.cancel();
    final path = activePath;
    isActivelyRecording = false;
    isActivelyPaused = false;
    activePath = null;

    if (path != null && !kIsWeb) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  @override
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  @override
  Future<bool> isRecording() async => isActivelyRecording;

  @override
  Future<bool> isPaused() async => isActivelyPaused;

  @override
  Future<void> dispose() async {
    _amplitudeSimTimer?.cancel();
    await _amplitudeController.close();
  }
}
