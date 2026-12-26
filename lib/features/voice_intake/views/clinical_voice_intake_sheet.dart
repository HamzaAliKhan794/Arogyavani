import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:web/web.dart' as web;
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/arogyavani_badge.dart';
import '../../../core/widgets/primary_button.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/voice_intake_provider.dart';
import '../widgets/audio_waveform_visualizer.dart';
import '../widgets/mic_record_button.dart';
import 'voice_recording_history_sheet.dart';

@JS('setSpeechLanguage')
external void _setWebSpeechLang(JSString lang);

@JS('startSpeechRecognition')
external void _startWebSpeech();

@JS('stopSpeechRecognition')
external JSString? _stopWebSpeech();

@JS('mediAssistLiveTranscript')
external JSString? _getLiveWebTranscript();

@JS('startAudioCapture')
external void _startAudioCapture();

@JS('stopAudioCapture')
external void _stopAudioCapture();

@JS('playRecordedAudio')
external JSBoolean _playRecordedAudio();

@JS('pauseRecordedAudio')
external void _pauseRecordedAudio();

class ClinicalVoiceIntakeSheet extends ConsumerStatefulWidget {
  const ClinicalVoiceIntakeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (context) => const ClinicalVoiceIntakeSheet(),
    );
  }

  @override
  ConsumerState<ClinicalVoiceIntakeSheet> createState() => _ClinicalVoiceIntakeSheetState();
}

class _ClinicalVoiceIntakeSheetState extends ConsumerState<ClinicalVoiceIntakeSheet> {
  late final TextEditingController _symptomsController;
  dynamic _pollTimer;

  @override
  void initState() {
    super.initState();
    _symptomsController = TextEditingController(
      text: ref.read(voiceIntakeProvider).spokenWords ?? '',
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _symptomsController.dispose();
    super.dispose();
  }

  void _handleSubmitIntake(BuildContext context) {
    final text = _symptomsController.text.trim();
    if (text.isNotEmpty) {
      ref.read(voiceIntakeProvider.notifier).setSpokenWords(text);
    }
    Navigator.pop(context);
    try {
      context.push(AppRoutes.aiScribe);
    } catch (_) {}
    ref.read(voiceIntakeProvider.notifier).uploadVoiceRecording();
  }

  @override
  Widget build(BuildContext context) {
    final intakeState = ref.watch(voiceIntakeProvider);
    final notifier = ref.read(voiceIntakeProvider.notifier);
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);
    final status = intakeState.status;

    double playbackProgress = 0.0;
    if (intakeState.elapsedDuration.inMilliseconds > 0) {
      playbackProgress = (intakeState.playbackPosition.inMilliseconds /
              intakeState.elapsedDuration.inMilliseconds)
          .clamp(0.0, 1.0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Drag Handle
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Top Actions Row: Re-record (left) & History / SOAP AI (right)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (status.isCaptured || status.isPlaying || status.isRecording || status.isPaused)
                  InkWell(
                    onTap: () {
                      _pollTimer?.cancel();
                      _symptomsController.clear();
                      notifier.reRecord();
                      setState(() {});
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.secondarySurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.borderSubtle, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.refresh_rounded, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            'Re-record',
                            style: AppStyles.badgeText.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 40),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => VoiceRecordingHistorySheet.show(context),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.history_rounded, size: 13, color: AppColors.medicalBlue),
                            const SizedBox(width: 4),
                            Text(
                              'History',
                              style: AppStyles.badgeText.copyWith(
                                color: AppColors.medicalBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ArogyavaniBadge.soapAi(),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 2. Heading
            Text(
              l10n.voiceIntakeTitle,
              style: AppStyles.heading2.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),

            // 3. Subtitle (Hindi, English, Regional)
            Text(
              l10n.voiceIntakeSubtitle,
              style: AppStyles.subtitle.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),

            // 4. Audio Waveform Visualizer
            AudioWaveformVisualizer(
              status: status,
              amplitudes: intakeState.amplitudes,
              playbackProgress: playbackProgress,
            ),
            const SizedBox(height: 18),

            // 5. Recording Timer
            Text(
              intakeState.formattedTimer,
              style: AppStyles.heading1.copyWith(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: status.isRecording ? AppColors.medicalBlue : AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),

            // 6. Dynamic Status Instruction Caption
            Text(
              status.isRecording
                  ? 'Listening... Speak symptoms, pain levels & duration'
                  : status.isPaused
                      ? 'Recording paused. Tap microphone to resume.'
                      : status.isCaptured
                          ? 'Recording captured. Preview, edit words below, or submit.'
                          : status.isPlaying
                              ? 'Playing back audio recording...'
                              : status.isUploading
                                  ? 'Encrypting & uploading voice intake...'
                                  : status.isUploaded
                                      ? 'Upload completed! Preparing AI scribe...'
                                      : status.isError
                                          ? 'Recording interrupted'
                                          : 'Tap microphone below to start speaking or type your symptoms',
              style: AppStyles.bodySmall.copyWith(
                color: status.isRecording
                    ? AppColors.medicalBlue
                    : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: status.isRecording ? FontWeight.w600 : FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Live Spoken Words / Symptoms Input Box
            TextFormField(
              controller: _symptomsController,
              onChanged: (val) {
                notifier.setSpokenWords(val);
                setState(() {});
              },
              maxLines: 2,
              decoration: InputDecoration(
                hintText: status.isRecording
                    ? 'Transcribing what you speak live...'
                    : 'Your spoken symptoms appear here (or type them directly)...',
                hintStyle: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary.withValues(alpha: 0.7)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.medicalBlue, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 7. Coral Error Banner (Image 8 Error State)
            if (status.isError || intakeState.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.coralBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.coralBorder, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.coralError),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        intakeState.errorMessage ?? 'Could not start recording. Please try again.',
                        style: AppStyles.bodySmall.copyWith(
                          color: AppColors.coralError,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('load_showcase_demo_voice_sample_button'),
                onPressed: () => notifier.loadShowcaseDemoSample(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.medicalBlueDark,
                  backgroundColor: AppColors.medicalBlueSoft.withValues(alpha: 0.5),
                  side: const BorderSide(color: AppColors.medicalBlue, width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                ),
                icon: const Icon(Icons.bolt_rounded, size: 16, color: Color(0xFFF59E0B)),
                label: const Text(
                  'Load Demo Voice Sample (Showcase)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Upload Error Banner (if upload failed while in captured state)
            if (intakeState.uploadError != null && !status.isError) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.coralBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.coralBorder, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 16, color: AppColors.coralError),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        intakeState.uploadError!,
                        style: AppStyles.bodySmall.copyWith(
                          color: AppColors.coralError,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 8. Microphone Button or Playback/Submit Controls
            if (status.isCaptured || status.isPlaying || status.isUploading || status.isUploaded) ...[
              // Audio Playback Preview Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: intakeState.isUploading
                        ? null
                        : () {
                            if (kIsWeb) {
                              try {
                                if (status.isPlaying) {
                                  _pauseRecordedAudio();
                                } else {
                                  _playRecordedAudio();
                                }
                              } catch (_) {}
                            }
                            notifier.togglePlayback();
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.medicalBlue,
                      side: const BorderSide(color: AppColors.borderSubtle),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    ),
                    icon: Icon(
                      status.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: Text(status.isPlaying ? 'Pause Preview' : 'Play Recording'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Upload progress indicator
              if (intakeState.isUploading && intakeState.uploadProgress != null) ...[
                LinearProgressIndicator(
                  value: intakeState.uploadProgress,
                  backgroundColor: const Color(0xFFEFF6FF),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.medicalBlue),
                ),
                const SizedBox(height: 10),
              ],

              // Submit CTA Button
              PrimaryButton(
                text: intakeState.isUploading ? 'Uploading Voice Intake...' : l10n.generateReport,
                isLoading: intakeState.isUploading,
                icon: Icons.auto_awesome_rounded,
                onPressed: intakeState.isUploading ? null : () => _handleSubmitIntake(context),
              ),
            ] else ...[
              // Prominent Circular Microphone Button (Image 8, 9, 10)
              MicRecordButton(
                status: status,
                onTap: () {
                  if (status.isRecording) {
                    _pollTimer?.cancel();
                    String? captured;
                    if (kIsWeb) {
                      try {
                        _stopAudioCapture();
                        captured = _stopWebSpeech()?.toDart;
                      } catch (_) {}
                    }
                    if (captured != null && captured.trim().isNotEmpty) {
                      _symptomsController.text = captured.trim();
                      notifier.setSpokenWords(captured.trim());
                    }
                    notifier.stopRecording();
                  } else {
                    if (kIsWeb) {
                      try {
                        final voicePref = ref.read(profileProvider).languagePreferences.voiceIntakeLanguage;
                        final langCode = voicePref.contains('Pure Hindi')
                            ? 'hi-IN'
                            : voicePref.contains('Pure English')
                                ? 'en-US'
                                : 'en-IN';
                        _setWebSpeechLang(langCode.toJS);
                        _startWebSpeech();
                        _startAudioCapture();
                      } catch (_) {}
                    }
                    notifier.startRecording();
                    // Poll live speech recognition transcript during recording
                    _pollTimer?.cancel();
                    _pollTimer = Stream.periodic(const Duration(milliseconds: 300)).listen((_) {
                      if (!mounted) return;
                      if (kIsWeb) {
                        try {
                          final liveText = _getLiveWebTranscript()?.toDart;
                          if (liveText != null && liveText.trim().isNotEmpty && liveText.trim() != _symptomsController.text.trim()) {
                            _symptomsController.text = liveText.trim();
                            notifier.setSpokenWords(liveText.trim());
                          }
                        } catch (_) {}
                      }
                    });
                  }
                },
              ),
              if (!status.isRecording && _symptomsController.text.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                PrimaryButton(
                  text: l10n.generateReport,
                  icon: Icons.auto_awesome_rounded,
                  onPressed: () => _handleSubmitIntake(context),
                ),
              ],
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
