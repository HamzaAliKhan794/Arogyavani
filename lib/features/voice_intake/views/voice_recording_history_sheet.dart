import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/arogyavani_badge.dart';
import '../../../core/widgets/global_state_views.dart';
import '../models/voice_recording_model.dart';
import '../providers/voice_history_provider.dart';

import '../../../core/constants/app_localizations.dart';
/// Modal bottom sheet displaying the authenticated patient's voice recordings history,
/// transcription processing states, draft transcripts, and retry actions.
class VoiceRecordingHistorySheet extends ConsumerStatefulWidget {
  const VoiceRecordingHistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const VoiceRecordingHistorySheet(),
    );
  }

  @override
  ConsumerState<VoiceRecordingHistorySheet> createState() => _VoiceRecordingHistorySheetState();
}

class _VoiceRecordingHistorySheetState extends ConsumerState<VoiceRecordingHistorySheet> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(voiceHistoryProvider.notifier).loadRecordings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceHistoryProvider);
    final notifier = ref.read(voiceHistoryProvider.notifier);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
            // Drag handle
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

            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Voice Recordings History',
                      style: AppStyles.heading2.copyWith(fontSize: 18),
                    ),
                    Text(
                      'Clinical symptom audio & transcripts',
                      style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Status Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: tr('All'),
                    isSelected: state.statusFilter == null,
                    onTap: () => notifier.loadRecordings(force: true),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: tr('Completed'),
                    isSelected: state.statusFilter == TranscriptionStatuses.completed,
                    onTap: () => notifier.loadRecordings(
                      status: TranscriptionStatuses.completed,
                      force: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: tr('Processing'),
                    isSelected: state.statusFilter == TranscriptionStatuses.processing,
                    onTap: () => notifier.loadRecordings(
                      status: TranscriptionStatuses.processing,
                      force: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: tr('Failed'),
                    isSelected: state.statusFilter == TranscriptionStatuses.failed,
                    onTap: () => notifier.loadRecordings(
                      status: TranscriptionStatuses.failed,
                      force: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Content List
            Expanded(
              child: _buildContent(context, state, notifier),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    VoiceHistoryState state,
    VoiceHistoryNotifier notifier,
  ) {
    if (state.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (state.errorMessage != null && state.recordings.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: ArogyavaniErrorView(
          message: state.errorMessage!,
          onRetry: () => notifier.loadRecordings(force: true),
        ),
      );
    }

    if (state.recordings.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: ArogyavaniEmptyState(
          icon: Icons.mic_none_rounded,
          title: tr('No Voice Recordings'),
          description: 'You have not uploaded any voice symptom recordings yet. Record your symptoms anytime using the microphone.',
        ),
      );
    }

    final dateFormat = DateFormat('dd MMM yyyy · hh:mm a');

    return ListView.separated(
      itemCount: state.recordings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (itemCtx, index) {
        final rec = state.recordings[index];
        return _VoiceRecordingCard(
          recording: rec,
          dateFormat: dateFormat,
          onTap: () => _showTranscriptModal(itemCtx, rec),
          onRetry: rec.canRetry
              ? () async {
                  final ok = await notifier.retryTranscription(rec.id);
                  if (!mounted || !ok) return;
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(tr('Transcription retry scheduled successfully.')),
                      backgroundColor: AppColors.emeraldSuccess,
                    ),
                  );
                }
              : null,
        );
      },
    );
  }

  void _showTranscriptModal(BuildContext context, VoiceRecordingModel rec) {
    ref.read(voiceHistoryProvider.notifier).selectRecording(rec);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TranscriptDetailModal(recording: rec),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.medicalBlue : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _VoiceRecordingCard extends StatelessWidget {
  final VoiceRecordingModel recording;
  final DateFormat dateFormat;
  final VoidCallback onTap;
  final VoidCallback? onRetry;

  const _VoiceRecordingCard({
    required this.recording,
    required this.dateFormat,
    required this.onTap,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    Color statusBg;
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (recording.transcriptionStatus) {
      case TranscriptionStatuses.completed:
        statusBg = const Color(0xFFDCFCE7);
        statusColor = const Color(0xFF15803D);
        statusLabel = 'Completed';
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      case TranscriptionStatuses.processing:
        statusBg = const Color(0xFFDBEAFE);
        statusColor = const Color(0xFF1D4ED8);
        statusLabel = 'Processing';
        statusIcon = Icons.hourglass_top_rounded;
        break;
      case TranscriptionStatuses.failed:
        statusBg = const Color(0xFFFEE2E2);
        statusColor = const Color(0xFFB91C1C);
        statusLabel = 'Failed';
        statusIcon = Icons.error_outline_rounded;
        break;
      case TranscriptionStatuses.pending:
      default:
        statusBg = const Color(0xFFFEF3C7);
        statusColor = const Color(0xFFB45309);
        statusLabel = 'Pending';
        statusIcon = Icons.schedule_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Title & Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.mic_rounded,
                          color: AppColors.medicalBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        VoiceRecordingContexts.getDisplayName(recording.recordingContext),
                        style: AppStyles.heading3.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 13, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Metadata Row: Duration, Size, Date
              Row(
                children: [
                  Text(
                    '${recording.formattedDuration} · ${recording.formattedFileSize}',
                    style: AppStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (recording.createdAt != null)
                    Text(
                      dateFormat.format(recording.createdAt!),
                      style: AppStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),

              if (recording.isCompleted) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push(
                          '${AppRoutes.clinicalExtractionReview}?recording_id=${recording.id}',
                        );
                      },
                      icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.medicalBlue),
                      label: Text(tr('Extract Clinical History')),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.medicalBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
              if (recording.isFailed && onRetry != null) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 14),
                      label: Text(tr('Retry Transcription')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.coralError,
                        side: const BorderSide(color: AppColors.coralError),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TranscriptDetailModal extends ConsumerStatefulWidget {
  final VoiceRecordingModel recording;

  const _TranscriptDetailModal({required this.recording});

  @override
  ConsumerState<_TranscriptDetailModal> createState() => _TranscriptDetailModalState();
}

class _TranscriptDetailModalState extends ConsumerState<_TranscriptDetailModal> {
  @override
  void initState() {
    super.initState();
    if (widget.recording.isCompleted) {
      Future.microtask(() {
        ref.read(voiceHistoryProvider.notifier).fetchTranscript(widget.recording.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(voiceHistoryProvider);
    final transcript = historyState.selectedTranscript;
    final isLoading = historyState.isLoadingTranscript;
    final error = historyState.transcriptError;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Intake Transcript',
                  style: AppStyles.heading2.copyWith(fontSize: 18),
                ),
                ArogyavaniBadge.soapAi(),
              ],
            ),
            const SizedBox(height: 12),

            // Clinical safety disclaimer banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      transcript?.disclaimer ??
                          'Unreviewed draft; not a verified clinical record or diagnosis.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF92400E),
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Transcript text or loading / pending state
            Expanded(
              child: SingleChildScrollView(
                child: _buildTranscriptBody(isLoading, error, transcript),
              ),
            ),
            const SizedBox(height: 16),

            if (widget.recording.isCompleted) ...[
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context); // Close transcript modal
                  Navigator.pop(context); // Close history sheet
                  context.push(
                    '${AppRoutes.clinicalExtractionReview}?recording_id=${widget.recording.id}',
                  );
                },
                icon: const Icon(Icons.auto_awesome, size: 16),
                label: Text(tr('Extract Clinical History with AI')),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.medicalBlue,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(tr('Close')),
              ),
            ] else ...[
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.medicalBlue,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(tr('Close')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTranscriptBody(
    bool isLoading,
    String? error,
    VoiceTranscriptModel? transcript,
  ) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          error,
          style: const TextStyle(color: AppColors.coralError),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (!widget.recording.isCompleted) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.hourglass_empty_rounded, size: 40, color: AppColors.medicalBlue),
            const SizedBox(height: 12),
            Text(
              'Transcription In Progress',
              style: AppStyles.heading3.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'The background speech recognition worker is currently processing this audio file. Please check back in a few moments.',
              style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (transcript != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (transcript.transcriptionConfidence != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Confidence: ${(transcript.transcriptionConfidence! * 100).toStringAsFixed(1)}%',
                style: AppStyles.bodySmall.copyWith(
                  color: AppColors.emeraldSuccess,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              transcript.transcriptionText,
              style: AppStyles.bodyMedium.copyWith(
                height: 1.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}
