import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/data/fake_auth_remote_data_source.dart';
import '../../auth/models/user_role.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../profile/providers/family_profiles_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../records/models/medical_record_model.dart';
import '../../records/providers/medical_records_provider.dart';
import '../models/clinical_report_model.dart';
import '../models/clinical_summary_model.dart';
import '../providers/clinical_report_provider.dart';
import '../providers/clinical_summary_provider.dart';
import '../widgets/chief_complaint_chip.dart';
import '../widgets/clinical_plan_card.dart';
import '../widgets/expandable_transcript_card.dart';
import '../widgets/physician_disclaimer_banner.dart';

/// Clinical Report screen providing patient clinical summary generation,
/// review, editing (with revision history preservation), and explicit confirmation.
class ClinicalReportScreen extends ConsumerStatefulWidget {
  final String? summaryId;

  const ClinicalReportScreen({
    super.key,
    this.summaryId,
  });

  @override
  ConsumerState<ClinicalReportScreen> createState() => _ClinicalReportScreenState();
}

class _ClinicalReportScreenState extends ConsumerState<ClinicalReportScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.summaryId != null && widget.summaryId!.isNotEmpty) {
      Future.microtask(() {
        ref.read(clinicalSummaryProvider.notifier).loadSummary(widget.summaryId!);
      });
    }
  }

  void _handleDone(BuildContext context, WidgetRef ref) {
    final isDoctor = ref.read(authProvider).role == UserRole.doctor;
    if (isDoctor) {
      context.go(AppRoutes.doctorDashboard);
      return;
    }
    ref.read(dashboardProvider.notifier).setWorkflowStep(3);
    context.go(AppRoutes.patientDashboard);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('Clinical Summary saved. Doctor can now review your health story.')),
        backgroundColor: AppColors.primaryTeal,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isMockAuth = ref.watch(authRemoteDataSourceProvider) is FakeAuthRemoteDataSource ||
        ApiConfig.isMockAuthEnabled;
    final isRealAuth = authState.isAuthenticated && !isMockAuth;

    final summaryState = ref.watch(clinicalSummaryProvider);
    final summaryNotifier = ref.read(clinicalSummaryProvider.notifier);
    final currentSummary = summaryState.currentSummary;

    // In real-auth mode:
    // 1. If currently generating, show the full generation loading state.
    // 2. If an error occurred and no summary is loaded, show the error state.
    // 3. If a real backend summary is available, render it.
    // 4. Otherwise, show the empty/prompt-to-generate state (NO fabricated sample data in real auth!).
    if (isRealAuth || currentSummary != null) {
      if (summaryState.isGenerating) {
        return _buildGeneratingScreen();
      }

      if (summaryState.errorMessage != null && currentSummary == null) {
        return _buildErrorScreen(summaryState.errorMessage!, summaryNotifier);
      }

      if (currentSummary != null) {
        return _buildBackendSummaryScreen(context, summaryState, summaryNotifier, currentSummary);
      }

      // Empty State for Real Auth (No sample data fabricated!)
      return _buildEmptyRealAuthScreen(context, summaryState, summaryNotifier);
    }

    // Prototype / Mock Mode Fallback (Allows existing widget tests and UI prototypes to function)
    return _buildPrototypeScreen(context);
  }

  // =========================================================================
  // Screen States for Real Backend Integration
  // =========================================================================

  Widget _buildGeneratingScreen() {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(tr('Generating Clinical Summary')),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.medicalBlue),
              const SizedBox(height: 24),
              Text(
                'Synthesizing Clinical Summary...',
                style: AppStyles.heading3.copyWith(fontSize: 17),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Analyzing exclusively confirmed medical history and completed intake extractions.',
                style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorScreen(String message, ClinicalSummaryNotifier notifier) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(tr('Clinical Summary')),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 52, color: AppColors.coralError),
              const SizedBox(height: 16),
              Text(tr('Unable to Generate Summary'), style: AppStyles.heading3),
              const SizedBox(height: 10),
              Text(
                message,
                style: AppStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => notifier.generateSummary(),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('Retry Generation')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.medicalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyRealAuthScreen(
    BuildContext context,
    ClinicalSummaryState summaryState,
    ClinicalSummaryNotifier notifier,
  ) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            final isDoctor = ref.read(authProvider).role == UserRole.doctor;
            context.go(isDoctor ? AppRoutes.doctorDashboard : AppRoutes.patientDashboard);
          },
        ),
        title: Text(
          'Clinical Summary',
          style: AppStyles.heading3.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.medicalBlueSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.summarize_outlined,
                    size: 48,
                    color: AppColors.medicalBlue,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'No Clinical Summary Generated Yet',
                  style: AppStyles.heading3.copyWith(fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'Generate an AI clinical summary synthesized strictly from your confirmed medical history and completed voice intake extractions.',
                  style: AppStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: summaryState.isGenerating ? null : () => notifier.generateSummary(),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text(
                    'Generate Clinical Summary',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.medicalBlue,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackendSummaryScreen(
    BuildContext context,
    ClinicalSummaryState state,
    ClinicalSummaryNotifier notifier,
    ClinicalSummaryResponse summary,
  ) {
    final dateFormat = DateFormat('MMM dd, yyyy · hh:mm a');

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            final isDoctor = ref.read(authProvider).role == UserRole.doctor;
            context.go(isDoctor ? AppRoutes.doctorDashboard : AppRoutes.patientDashboard);
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Doctor-Ready Clinical Report',
              style: AppStyles.heading3.copyWith(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              summary.displayStateLabel,
              style: AppStyles.bodySmall.copyWith(
                color: _getStatusColor(summary.summaryState),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(child: _buildStatusBadge(summary.summaryState)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Mandatory Physician Review Banner
                    const PhysicianDisclaimerBanner(),
                    const SizedBox(height: 14),

                    // Model Attribution / AI Provider Disclosure Banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: summary.isMock ? const Color(0xFFF5F3FF) : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: summary.isMock ? const Color(0xFFDDD6FE) : const Color(0xFFBBF7D0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            summary.isMock ? Icons.science_outlined : Icons.auto_awesome,
                            size: 16,
                            color: summary.isMock ? const Color(0xFF7C3AED) : const Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              summary.isMock
                                  ? 'Provider: ${summary.aiModelName} (${summary.aiModelVersion}) · [Mock Provider]'
                                  : 'Provider: ${summary.aiModelName} (${summary.aiModelVersion}) · AI Clinical Model',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: summary.isMock ? const Color(0xFF6D28D9) : const Color(0xFF15803D),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Revision chain banner
                    if (summary.parentSummaryId != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.history_rounded, size: 16, color: AppColors.medicalBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Amended revision linked to prior draft: ${summary.parentSummaryId!.substring(0, 8)}...',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF1E40AF),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Update error alert (if any)
                    if (state.updateError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Text(
                          state.updateError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.coralError,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 2. Chief Complaint Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Chief Complaint:',
                          style: AppStyles.heading3.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (summary.canEdit)
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.medicalBlue),
                            onPressed: () => _showEditDialog(
                              context,
                              'Edit Chief Complaint',
                              state.activeChiefComplaint ?? '',
                              notifier.updateChiefComplaint,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (state.activeChiefComplaint != null &&
                        state.activeChiefComplaint!.trim().isNotEmpty)
                      ChiefComplaintChip(label: state.activeChiefComplaint!)
                    else
                      Text(
                        'None reported.',
                        style: AppStyles.bodySmall.copyWith(fontStyle: FontStyle.italic),
                      ),
                    const SizedBox(height: 18),

                    // 3. History of Present Illness (HPI) Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'History of Present Illness (HPI):',
                          style: AppStyles.heading3.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (summary.canEdit)
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.medicalBlue),
                            onPressed: () => _showEditDialog(
                              context,
                              'Edit History of Present Illness',
                              state.activeHpi ?? '',
                              notifier.updateHpi,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildSoapCard(
                      content: state.activeHpi ?? 'None reported.',
                      icon: Icons.history_edu_rounded,
                      iconColor: AppColors.medicalBlue,
                    ),
                    const SizedBox(height: 20),

                    // 4. Structured SOAP Sections
                    _buildSoapSectionHeader('Subjective (S) — Patient Background', () {
                      if (summary.canEdit) {
                        _showEditDialog(
                          context,
                          'Edit Subjective',
                          state.activeSubjective ?? '',
                          notifier.updateSubjective,
                        );
                      }
                    }, summary.canEdit),
                    const SizedBox(height: 8),
                    _buildSoapCard(
                      content: state.activeSubjective ?? 'None reported.',
                      icon: Icons.person_outline_rounded,
                      iconColor: const Color(0xFF0284C7),
                    ),
                    const SizedBox(height: 18),

                    _buildSoapSectionHeader('Objective (O) — Factual Observations', () {
                      if (summary.canEdit) {
                        _showEditDialog(
                          context,
                          'Edit Objective',
                          state.activeObjective ?? '',
                          notifier.updateObjective,
                        );
                      }
                    }, summary.canEdit),
                    const SizedBox(height: 8),
                    _buildSoapCard(
                      content: state.activeObjective ?? 'None reported.',
                      icon: Icons.biotech_outlined,
                      iconColor: const Color(0xFF0D9488),
                    ),
                    const SizedBox(height: 18),

                    _buildSoapSectionHeader('Assessment (A) — Clinical Observations', () {
                      if (summary.canEdit) {
                        _showEditDialog(
                          context,
                          'Edit Assessment',
                          state.activeAssessment ?? '',
                          notifier.updateAssessment,
                        );
                      }
                    }, summary.canEdit),
                    const SizedBox(height: 8),
                    _buildSoapCard(
                      content: state.activeAssessment ?? 'None reported.',
                      icon: Icons.rate_review_outlined,
                      iconColor: const Color(0xFFD97706),
                    ),
                    const SizedBox(height: 18),

                    _buildSoapSectionHeader('Plan (P) — Follow-up & Care Plan', () {
                      if (summary.canEdit) {
                        _showEditDialog(
                          context,
                          'Edit Plan',
                          state.activePlan ?? '',
                          notifier.updatePlan,
                        );
                      }
                    }, summary.canEdit),
                    const SizedBox(height: 8),
                    _buildSoapCard(
                      content: state.activePlan ?? 'None reported.',
                      icon: Icons.playlist_add_check_rounded,
                      iconColor: AppColors.emeraldSuccess,
                    ),
                    const SizedBox(height: 24),

                    // Metadata footer
                    Text(
                      'Created on ${dateFormat.format(summary.createdAt)} · Prompt ${summary.promptTemplateVersion}',
                      style: AppStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Actions Bar
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (summary.canEdit && state.hasUnsavedChanges) ...[
                    OutlinedButton.icon(
                      onPressed: state.isUpdating
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final ok = await notifier.saveDraft();
                              if (mounted && ok) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(tr('New revision saved successfully.')),
                                    backgroundColor: Color(0xFF166534),
                                  ),
                                );
                              }
                            },
                      icon: state.isUpdating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(state.isUpdating ? 'Saving Revision...' : 'Save Amendments (New Revision)'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (summary.canConfirm) ...[
                    FilledButton.icon(
                      onPressed: state.isConfirming
                          ? null
                          : () => _showConfirmationModal(context, summary, notifier),
                      icon: state.isConfirming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(
                        state.isConfirming ? 'Finalizing...' : 'Confirm Clinical Summary',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.medicalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ] else ...[
                    PrimaryButton(
                      text: tr('Done & Return to Dashboard'),
                      height: 52,
                      borderRadius: 14,
                      onPressed: () => _handleDone(context, ref),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoapSectionHeader(String title, VoidCallback onEdit, bool canEdit) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppStyles.heading3.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (canEdit)
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.medicalBlue),
            onPressed: onEdit,
          ),
      ],
    );
  }

  Widget _buildSoapCard({
    required String content,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
        boxShadow: AppStyles.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              content,
              style: AppStyles.bodyRegular.copyWith(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case SummaryStates.finalized:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        label = 'Confirmed';
        break;
      case SummaryStates.doctorReviewed:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF1E40AF);
        label = 'Doctor Reviewed';
        break;
      case SummaryStates.superseded:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF64748B);
        label = 'Superseded';
        break;
      case SummaryStates.aiDraft:
      default:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = 'AI Draft';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case SummaryStates.finalized:
        return const Color(0xFF166534);
      case SummaryStates.doctorReviewed:
        return AppColors.medicalBlue;
      case SummaryStates.superseded:
        return AppColors.textMuted;
      case SummaryStates.aiDraft:
      default:
        return const Color(0xFFB45309);
    }
  }

  void _showConfirmationModal(
    BuildContext context,
    ClinicalSummaryResponse summary,
    ClinicalSummaryNotifier notifier,
  ) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.verified_outlined, color: AppColors.medicalBlue),
            SizedBox(width: 8),
            Text(tr('Confirm Clinical Summary')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Are you sure you want to finalize this clinical summary?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 10),
            Text(
              '• AI-generated summaries may contain discrepancies and should be reviewed for accuracy.\n'
              '• Confirming finalizes this record for doctor review.\n'
              '• Underlying confirmed medical history records will NOT be modified.',
              style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: Text(tr('Review More')),
          ),
          FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(dCtx);
              final result = await notifier.confirmSummary(summary.id);
              if (mounted && result != null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(tr('Clinical summary confirmed and finalized for doctor consultation.')),
                    backgroundColor: Color(0xFF166534),
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.medicalBlue),
            child: Text(tr('Confirm & Finalize')),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
    BuildContext context,
    String title,
    String initialValue,
    void Function(String?) onSave,
  ) {
    final ctrl = TextEditingController(text: initialValue);
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: tr('Enter amendments here...'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              onSave(ctrl.text.trim());
              Navigator.pop(dCtx);
            },
            child: Text(tr('Apply')),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Prototype / Mock Mode Fallback (Preserves Phase 5 Widget Tests)
  // =========================================================================

  Widget _buildPrototypeScreen(BuildContext context) {
    final reportState = ref.watch(clinicalReportProvider);
    final report = reportState.currentReport;
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            final isDoctor = ref.read(authProvider).role == UserRole.doctor;
            context.go(isDoctor ? AppRoutes.doctorDashboard : AppRoutes.patientDashboard);
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.clinicalReportTitle,
              style: AppStyles.heading3.copyWith(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              report.tokenNumber,
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh Report'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tr('Showing your latest clinical report.')),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PhysicianDisclaimerBanner(),
                    const SizedBox(height: 14),
                    _buildPatientInfoBanner(report),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: report.chiefComplaints
                          .map((complaint) => ChiefComplaintChip(label: complaint))
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.hpiLabel,
                      style: AppStyles.heading3.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                        boxShadow: AppStyles.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.hpiNarrative,
                            style: AppStyles.bodyRegular.copyWith(
                              fontSize: 14,
                              height: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(height: 1, color: AppColors.borderSubtle),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.shield_outlined, size: 16, color: AppColors.medicalBlue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Allergies: ${report.knownAllergies}',
                                  style: AppStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ClinicalPlanCard(
                      provisionalAssessment: report.provisionalAssessment,
                      recommendedActions: report.recommendedActions,
                    ),
                    const SizedBox(height: 20),
                    ..._buildUploadedOcrRecordsSection(),
                    ExpandableTranscriptCard(
                      transcript: report.originalTranscript,
                      isExpanded: reportState.isTranscriptExpanded,
                      onToggle: () => ref.read(clinicalReportProvider.notifier).toggleTranscript(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: PrimaryButton(
                text: l10n.doneReturnDashboard,
                height: 52,
                borderRadius: 14,
                onPressed: () => _handleDone(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientInfoBanner(ClinicalReportModel report) {
    final p = ref.watch(profileProvider).effectivePatientProfile;
    final activeMember = ref.watch(familyProfilesProvider).activeMember;

    final isProxy = activeMember != null;
    final displayName = isProxy
        ? '${activeMember.fullName} (${activeMember.relationshipLabel})'
        : ((report.patientSpokenName != 'Live Patient' && report.patientSpokenName.isNotEmpty)
            ? report.patientSpokenName
            : (p.fullName.isNotEmpty ? p.fullName : 'Patient'));
    final genderLabel = isProxy ? activeMember.genderLabel : p.gender;
    final ageLabel = isProxy
        ? (activeMember.age != null ? '${activeMember.age} yrs' : 'Age N/A')
        : (p.age > 0 ? '${p.age} yrs' : 'Age N/A');
    final bloodLabel = isProxy
        ? (activeMember.bloodGroup ?? 'N/A')
        : (p.bloodGroup.isNotEmpty ? p.bloodGroup : 'N/A');
    final phoneLabel = p.mobileNumber.isNotEmpty ? p.mobileNumber : 'Phone not set';
    final abhaLabel = isProxy
        ? (activeMember.abhaNumber ?? 'Proxy Profile')
        : (p.abhaId.isNotEmpty ? p.abhaId : 'ABHA not linked');
    final allergyBanner = isProxy && activeMember.allergies != null && activeMember.allergies!.isNotEmpty
        ? activeMember.allergies!
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isProxy ? const Color(0xFFFFFBEB) : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isProxy ? const Color(0xFFF59E0B) : AppColors.borderSubtle,
          width: 1.2,
        ),
        boxShadow: AppStyles.cardShadow,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isProxy
                ? activeMember.accentColor.withValues(alpha: 0.14)
                : AppColors.medicalBlueSoft,
            child: isProxy
                ? Icon(activeMember.icon, color: activeMember.accentColor, size: 22)
                : Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : 'P',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.medicalBlue),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppStyles.heading3.copyWith(fontSize: 15.5, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '$genderLabel · $ageLabel · Blood: $bloodLabel',
                  style: AppStyles.bodySmall.copyWith(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '$phoneLabel · $abhaLabel',
                  style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textMuted),
                ),
                if (allergyBanner != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Allergies: $allergyBanner',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.coralError),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildUploadedOcrRecordsSection() {
    final recordsState = ref.watch(medicalRecordsProvider);
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);
    final labs = recordsState.labReports;
    final rxs = recordsState.prescriptions;
    if (labs.isEmpty && rxs.isEmpty) return const [];

    return [
      Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, size: 18, color: Color(0xFF7C3AED)),
          const SizedBox(width: 8),
          Text(
            l10n.uploadedOcrSection,
            style: AppStyles.heading3.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFDDD6FE), width: 1.2),
          boxShadow: AppStyles.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (labs.isNotEmpty) ...[
              Text(
                'Lab Reports (${labs.length})',
                style: AppStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.medicalBlue,
                ),
              ),
              const SizedBox(height: 6),
              ...labs.map(
                (lab) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lab.testName} · ${lab.labName}',
                        style: AppStyles.bodyRegular.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (lab.parameters.isNotEmpty)
                        Text(
                          lab.parameters
                              .map((p) =>
                                  '${p.name}: ${p.value} ${p.unit}${p.isAbnormal ? " (Flag)" : ""}')
                              .join(' • '),
                          style: AppStyles.bodySmall.copyWith(
                            fontSize: 12,
                            color: lab.status == LabReportStatus.attentionNeeded
                                ? AppColors.coralError
                                : AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (labs.isNotEmpty && rxs.isNotEmpty)
              const Divider(height: 16, color: AppColors.borderSubtle),
            if (rxs.isNotEmpty) ...[
              Text(
                'Prescriptions (${rxs.length})',
                style: AppStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryTeal,
                ),
              ),
              const SizedBox(height: 6),
              ...rxs.map(
                (rx) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${rx.doctorName} · ${rx.diagnosis}',
                        style: AppStyles.bodyRegular.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (rx.medications.isNotEmpty)
                        Text(
                          rx.medications
                              .map((m) => '${m.name} ${m.dosage} (${m.frequency})')
                              .join(' • '),
                          style: AppStyles.bodySmall.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),
    ];
  }
}
