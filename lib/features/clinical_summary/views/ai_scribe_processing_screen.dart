import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../auth/data/fake_auth_remote_data_source.dart';
import '../../auth/providers/auth_provider.dart';
import '../../voice_intake/models/voice_intake_state.dart';
import '../../voice_intake/models/voice_recording_model.dart';
import '../../voice_intake/providers/voice_intake_provider.dart';
import '../providers/clinical_report_provider.dart';
import '../providers/clinical_summary_provider.dart';

class AiScribeProcessingScreen extends ConsumerStatefulWidget {
  const AiScribeProcessingScreen({super.key});

  @override
  ConsumerState<AiScribeProcessingScreen> createState() => _AiScribeProcessingScreenState();
}

class _AiScribeProcessingScreenState extends ConsumerState<AiScribeProcessingScreen> {
  int _activeStage = 1;
  bool _isProcessing = false;
  String? _errorMessage;
  Timer? _step1Timer;
  Timer? _step2Timer;
  Timer? _step3Timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startPipeline();
    });
  }

  @override
  void dispose() {
    _step1Timer?.cancel();
    _step2Timer?.cancel();
    _step3Timer?.cancel();
    super.dispose();
  }

  void _startPipeline() {
    if (_isProcessing) return;

    final isMockMode = ref.read(authRemoteDataSourceProvider) is FakeAuthRemoteDataSource ||
        ApiConfig.isMockAuthEnabled ||
        ref.read(voiceIntakeProvider).isMock;

    if (isMockMode) {
      _runMockPipeline();
    } else {
      _runRealPipeline();
    }
  }

  void _runMockPipeline() {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _activeStage = 1;
    });

    _step1Timer?.cancel();
    _step1Timer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _activeStage = 2);
    });

    _step2Timer?.cancel();
    _step2Timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _activeStage = 3);
    });

    _step3Timer?.cancel();
    _step3Timer = Timer(const Duration(milliseconds: 2300), () {
      if (mounted) {
        setState(() {
          _activeStage = 4;
          _isProcessing = false;
        });
        ref.read(clinicalReportProvider.notifier).setProcessingStage(4);
        if (GoRouter.maybeOf(context) != null) {
          context.pushReplacement(AppRoutes.clinicalReport);
        }
      }
    });
  }

  /// Runs the full asynchronous clinical intake & summary pipeline:
  /// Stage 1: Upload audio file to FastAPI & Supabase object storage
  /// Stage 2: Request / poll transcription from Faster-Whisper
  /// Stage 3: Synthesize clinical SOAP summary using confirmed patient records
  Future<void> _runRealPipeline() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _activeStage = 1;
    });

    final voiceNotifier = ref.read(voiceIntakeProvider.notifier);
    final voiceState = ref.read(voiceIntakeProvider);

    // -----------------------------------------------------------------
    // Stage 1: Audio Upload to FastAPI Backend
    // -----------------------------------------------------------------
    VoiceRecordingModel? recording = voiceState.lastUploadedRecording;

    if (recording == null || voiceState.status != IntakeRecordingStatus.uploaded) {
      final uploadSuccess = await voiceNotifier.uploadVoiceRecording();
      if (!mounted) return;

      final updatedVoiceState = ref.read(voiceIntakeProvider);
      if (!uploadSuccess || updatedVoiceState.uploadError != null) {
        setState(() {
          _isProcessing = false;
          _errorMessage = updatedVoiceState.uploadError ??
              'Audio upload failed. The server could not store the recording in private storage.';
        });
        return;
      }
      recording = updatedVoiceState.lastUploadedRecording;
    }

    if (recording == null) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'No voice recording found to transcribe.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _activeStage = 2);

    // -----------------------------------------------------------------
    // Stage 2: Faster-Whisper Speech-to-Text / Fetch Transcript
    // -----------------------------------------------------------------
    try {
      await voiceNotifier.fetchTranscript(recording.id);
      if (!mounted) return;
    } catch (_) {
      // Background transcription may still be in progress; proceed to summary
    }

    if (!mounted) return;
    setState(() => _activeStage = 3);

    // -----------------------------------------------------------------
    // Stage 3: Structuring SOAP & Synthesizing Doctor-Ready Summary
    // -----------------------------------------------------------------
    try {
      final summaryNotifier = ref.read(clinicalSummaryProvider.notifier);
      final summary = await summaryNotifier.generateSummary(
        voiceRecordingId: recording.id,
      );

      if (!mounted) return;

      if (summary == null && ref.read(clinicalSummaryProvider).errorMessage != null) {
        setState(() {
          _isProcessing = false;
          _errorMessage = ref.read(clinicalSummaryProvider).errorMessage;
        });
        return;
      }

      setState(() {
        _activeStage = 4;
        _isProcessing = false;
      });
      ref.read(clinicalReportProvider.notifier).setProcessingStage(4);

      // Automatic navigation to Doctor-Ready Report Screen
      if (mounted && GoRouter.maybeOf(context) != null) {
        context.pushReplacement(AppRoutes.clinicalReport);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Failed to generate clinical summary: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Doctor-Ready Clinical Report',
              style: AppStyles.heading3.copyWith(fontSize: 16),
            ),
            Text(
              'OPD Consultation',
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Restart Pipeline',
            onPressed: _isProcessing ? null : _startPipeline,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 2),

              // Animated Circular Progress or Error Icon
              if (_errorMessage != null)
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.coralBg,
                    border: Border.all(
                      color: AppColors.coralBorder,
                      width: 2.5,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.cloud_off_rounded,
                      size: 44,
                      color: AppColors.coralError,
                    ),
                  ),
                )
              else
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEFF6FF),
                    border: Border.all(
                      color: const Color(0xFFDBEAFE),
                      width: 3,
                    ),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.medicalBlue),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 28),

              // Heading
              Text(
                _errorMessage != null ? 'Pipeline Interrupted' : 'AI Medical Scribe Active',
                style: AppStyles.heading1.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _errorMessage != null ? AppColors.coralError : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              // Processing Description or Error Details Banner
              if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.coralBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.coralBorder, width: 1),
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.coralError),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppStyles.bodySmall.copyWith(
                                color: AppColors.coralError,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.borderSubtle),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded, size: 15),
                            label: const Text('Back to Intake', style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            key: const Key('retry_ai_scribe_pipeline_button'),
                            onPressed: _startPipeline,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.medicalBlue,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 15),
                            label: const Text('Retry Upload', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                Text(
                  'Faster-Whisper is translating your audio &\nextracting clinical SOAP findings...',
                  style: AppStyles.subtitle.copyWith(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 28),

              // Three-stage Animated Checklist
              Center(
                child: IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ChecklistStep(
                        stepNumber: 1,
                        label: 'Audio Upload Received',
                        isCompleted: _activeStage > 1,
                        isActive: _activeStage == 1 && _errorMessage == null,
                        hasError: _activeStage == 1 && _errorMessage != null,
                      ),
                      const SizedBox(height: 16),
                      _ChecklistStep(
                        stepNumber: 2,
                        label: 'Faster-Whisper Speech-to-Text',
                        isCompleted: _activeStage > 2,
                        isActive: _activeStage == 2 && _errorMessage == null,
                        hasError: _activeStage == 2 && _errorMessage != null,
                      ),
                      const SizedBox(height: 16),
                      _ChecklistStep(
                        stepNumber: 3,
                        label: 'Structuring Chief Complaints & Allergies',
                        isCompleted: _activeStage > 3,
                        isActive: _activeStage == 3 && _errorMessage == null,
                        hasError: _activeStage == 3 && _errorMessage != null,
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChecklistStep extends StatelessWidget {
  final int stepNumber;
  final String label;
  final bool isCompleted;
  final bool isActive;
  final bool hasError;

  const _ChecklistStep({
    required this.stepNumber,
    required this.label,
    required this.isCompleted,
    required this.isActive,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (hasError)
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.coralError,
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 15,
              color: Colors.white,
            ),
          )
        else if (isCompleted)
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.emeraldSuccess,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 15,
              color: Colors.white,
            ),
          )
        else if (isActive)
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.medicalBlue),
            ),
          )
        else
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderSubtle, width: 1.5),
            ),
            child: Center(
              child: Text(
                '$stepNumber',
                style: AppStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        const SizedBox(width: 14),
        Text(
          '$stepNumber. $label',
          style: AppStyles.bodyMedium.copyWith(
            fontWeight: isCompleted || isActive ? FontWeight.w600 : FontWeight.w400,
            color: hasError
                ? AppColors.coralError
                : isCompleted
                    ? AppColors.textPrimary
                    : isActive
                        ? AppColors.medicalBlue
                        : AppColors.textSecondary,
            fontSize: 14.5,
          ),
        ),
      ],
    );
  }
}
