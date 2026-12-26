import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:arogyavani/core/network/api_config.dart';
import 'package:arogyavani/core/network/api_exception.dart';
import 'package:arogyavani/core/utils/local_storage_bridge.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import '../data/fake_voice_remote_data_source.dart';
import '../models/voice_recording_model.dart';
import 'voice_intake_provider.dart';

/// State for the voice recording history and transcript inspection.
class VoiceHistoryState {
  final List<VoiceRecordingModel> recordings;
  final int totalCount;
  final bool isLoading;
  final String? errorMessage;
  final String? statusFilter;
  final VoiceRecordingModel? selectedRecording;
  final VoiceTranscriptModel? selectedTranscript;
  final bool isLoadingTranscript;
  final String? transcriptError;
  final bool isRetrying;
  final String? retryMessage;

  const VoiceHistoryState({
    this.recordings = const [],
    this.totalCount = 0,
    this.isLoading = false,
    this.errorMessage,
    this.statusFilter,
    this.selectedRecording,
    this.selectedTranscript,
    this.isLoadingTranscript = false,
    this.transcriptError,
    this.isRetrying = false,
    this.retryMessage,
  });

  VoiceHistoryState copyWith({
    List<VoiceRecordingModel>? recordings,
    int? totalCount,
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? statusFilter,
    bool clearStatusFilter = false,
    VoiceRecordingModel? selectedRecording,
    bool clearSelectedRecording = false,
    VoiceTranscriptModel? selectedTranscript,
    bool clearSelectedTranscript = false,
    bool? isLoadingTranscript,
    String? transcriptError,
    bool clearTranscriptError = false,
    bool? isRetrying,
    String? retryMessage,
    bool clearRetryMessage = false,
  }) {
    return VoiceHistoryState(
      recordings: recordings ?? this.recordings,
      totalCount: totalCount ?? this.totalCount,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      statusFilter: clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      selectedRecording:
          clearSelectedRecording ? null : (selectedRecording ?? this.selectedRecording),
      selectedTranscript:
          clearSelectedTranscript ? null : (selectedTranscript ?? this.selectedTranscript),
      isLoadingTranscript: isLoadingTranscript ?? this.isLoadingTranscript,
      transcriptError: clearTranscriptError ? null : (transcriptError ?? this.transcriptError),
      isRetrying: isRetrying ?? this.isRetrying,
      retryMessage: clearRetryMessage ? null : (retryMessage ?? this.retryMessage),
    );
  }
}

class VoiceHistoryNotifier extends Notifier<VoiceHistoryState> {
  final List<VoiceRecordingModel> _liveRecordings = [];
  final Map<String, VoiceTranscriptModel> _liveTranscripts = {};
  bool _hydrated = false;

  void _hydrateFromStorage() {
    if (_hydrated) return;
    _hydrated = true;
    final raw = LocalStorageBridge.load('voice_history');
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final id = m['id']?.toString() ?? '';
        final transcriptText = m['transcript']?.toString() ?? '';
        final durationSec = m['durationSeconds'] is int ? m['durationSeconds'] as int : 8;
        final lang = m['languageCode']?.toString() ?? 'en';
        final createdAt = DateTime.tryParse(m['createdAt']?.toString() ?? '') ?? DateTime.now();
        final patientId = m['patientId']?.toString() ?? 'local-patient';
        final rec = VoiceRecordingModel(
          id: id,
          patientId: patientId,
          mimeType: 'audio/webm',
          fileSizeBytes: (durationSec * 16000).clamp(16000, 10485760),
          durationSeconds: durationSec,
          languageCode: lang,
          recordingContext: VoiceRecordingContexts.symptomIntake,
          transcriptionStatus: TranscriptionStatuses.completed,
          retentionStatus: 'active',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        _liveRecordings.add(rec);
        _liveTranscripts[id] = VoiceTranscriptModel(
          recordingId: id,
          patientId: patientId,
          transcriptionStatus: 'completed',
          transcriptionText: transcriptText,
          transcriptionConfidence: 0.96,
          transcriptionService: 'gemini-3.5-flash-lite',
          languageCode: lang,
          reviewStatus: 'unreviewed',
          disclaimer: 'AI-generated transcript from live voice intake; review with your physician.',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
      }
    } catch (_) {}
  }

  void _persistToStorage() {
    try {
      final encoded = _liveRecordings.map((r) => {
            'id': r.id,
            'patientId': r.patientId,
            'durationSeconds': r.durationSeconds,
            'languageCode': r.languageCode,
            'createdAt': (r.createdAt ?? DateTime.now()).toIso8601String(),
            'transcript': _liveTranscripts[r.id]?.transcriptionText ?? '',
          }).toList();
      LocalStorageBridge.save('voice_history', jsonEncode(encoded));
    } catch (_) {}
  }

  @override
  VoiceHistoryState build() {
    _hydrateFromStorage();
    return const VoiceHistoryState();
  }

  /// Adds a live voice/text intake to the top of Voice Recordings History.
  void addLiveRecording({
    required String transcript,
    int durationSeconds = 10,
    String languageCode = 'en',
  }) {
    _hydrateFromStorage();
    final now = DateTime.now();
    final id = 'live-${now.millisecondsSinceEpoch}';
    final rec = VoiceRecordingModel(
      id: id,
      patientId: ref.read(authProvider).user?.id ?? 'local-patient',
      mimeType: 'audio/webm',
      fileSizeBytes: (durationSeconds * 16000).clamp(16000, 10485760),
      durationSeconds: durationSeconds > 0 ? durationSeconds : 8,
      languageCode: languageCode,
      recordingContext: VoiceRecordingContexts.symptomIntake,
      transcriptionStatus: TranscriptionStatuses.completed,
      retentionStatus: 'active',
      createdAt: now,
      updatedAt: now,
    );
    _liveRecordings.insert(0, rec);
    _liveTranscripts[id] = VoiceTranscriptModel(
      recordingId: id,
      patientId: rec.patientId,
      transcriptionStatus: 'completed',
      transcriptionText: transcript,
      transcriptionConfidence: 0.96,
      transcriptionService: 'gemini-3.5-flash-lite',
      languageCode: languageCode,
      reviewStatus: 'unreviewed',
      disclaimer: 'AI-generated transcript from live voice intake; review with your physician.',
      createdAt: now,
      updatedAt: now,
    );
    _persistToStorage();
    state = state.copyWith(
      recordings: [..._liveRecordings, ...state.recordings.where((r) => !r.id.startsWith('live-'))],
      totalCount: _liveRecordings.length + state.recordings.where((r) => !r.id.startsWith('live-')).length,
    );
  }

  /// Loads voice recordings for the authenticated patient with optional status filtering.
  Future<bool> loadRecordings({String? status, bool force = false}) async {
    if (state.isLoading && !force) return false;

    final isMock = ApiConfig.isMockAuthEnabled;
    final isAuthenticated = ref.read(authProvider).isAuthenticated;

    // Offline / Local-only mode: show only real user-created intakes (no fake seeded samples)
    if (isMock || !isAuthenticated) {
      _hydrateFromStorage();
      var filtered = List<VoiceRecordingModel>.from(_liveRecordings);
      if (status != null && status.isNotEmpty) {
        filtered = filtered.where((r) => r.transcriptionStatus == status).toList();
      }

      state = state.copyWith(
        recordings: filtered,
        totalCount: filtered.length,
        isLoading: false,
        statusFilter: status,
        clearErrorMessage: true,
      );
      return true;
    }

    state = state.copyWith(
      isLoading: true,
      clearErrorMessage: true,
      statusFilter: status,
    );

    try {
      final repo = ref.read(voiceRepositoryProvider);
      final list = await repo.listVoiceRecordings(status: status);

      state = state.copyWith(
        recordings: list.items,
        totalCount: list.total,
        isLoading: false,
        clearErrorMessage: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load voice recordings from server.',
      );
      return false;
    }
  }

  /// Selects a recording for detail and transcript inspection.
  void selectRecording(VoiceRecordingModel recording) {
    state = state.copyWith(
      selectedRecording: recording,
      clearSelectedTranscript: true,
      clearTranscriptError: true,
    );
  }

  /// Fetches transcript text for a specific voice recording.
  Future<VoiceTranscriptModel?> fetchTranscript(String recordingId) async {
    if (_liveTranscripts.containsKey(recordingId)) {
      final localTranscript = _liveTranscripts[recordingId]!;
      state = state.copyWith(
        selectedTranscript: localTranscript,
        isLoadingTranscript: false,
        clearTranscriptError: true,
      );
      return localTranscript;
    }

    state = state.copyWith(
      isLoadingTranscript: true,
      clearTranscriptError: true,
    );

    try {
      final repo = ref.read(voiceRepositoryProvider);
      final transcript = await repo.getVoiceTranscript(recordingId);

      state = state.copyWith(
        selectedTranscript: transcript,
        isLoadingTranscript: false,
        clearTranscriptError: true,
      );
      return transcript;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingTranscript: false,
        transcriptError: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoadingTranscript: false,
        transcriptError: 'Failed to retrieve transcript.',
      );
      return null;
    }
  }

  /// Requests a transcription retry for an eligible failed voice recording.
  Future<bool> retryTranscription(String recordingId) async {
    state = state.copyWith(isRetrying: true, clearRetryMessage: true);

    try {
      final repo = ref.read(voiceRepositoryProvider);
      final result = await repo.retryVoiceTranscription(recordingId);

      // Update recording in list
      final updatedList = state.recordings.map((r) {
        if (r.id == recordingId) {
          return result.recording;
        }
        return r;
      }).toList();

      state = state.copyWith(
        recordings: updatedList,
        selectedRecording: state.selectedRecording?.id == recordingId
            ? result.recording
            : state.selectedRecording,
        isRetrying: false,
        retryMessage: result.message,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isRetrying: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isRetrying: false,
        errorMessage: 'Failed to request transcription retry.',
      );
      return false;
    }
  }
}

final voiceHistoryProvider = NotifierProvider<VoiceHistoryNotifier, VoiceHistoryState>(
  VoiceHistoryNotifier.new,
);
