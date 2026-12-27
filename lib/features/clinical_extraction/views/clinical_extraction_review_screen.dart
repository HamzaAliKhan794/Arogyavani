import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:arogyavani/core/constants/app_colors.dart';
import 'package:arogyavani/core/constants/app_styles.dart';
import 'package:arogyavani/core/widgets/arogyavani_badge.dart';
import '../models/clinical_extraction_model.dart';
import '../providers/clinical_extraction_provider.dart';

import '../../../core/constants/app_localizations.dart';
/// Patient screen for reviewing, editing, and explicitly confirming
/// AI-extracted clinical information from voice recordings.
class ClinicalExtractionReviewScreen extends ConsumerStatefulWidget {
  final String? extractionId;
  final String? recordingId;

  const ClinicalExtractionReviewScreen({
    super.key,
    this.extractionId,
    this.recordingId,
  });

  @override
  ConsumerState<ClinicalExtractionReviewScreen> createState() =>
      _ClinicalExtractionReviewScreenState();
}

class _ClinicalExtractionReviewScreenState
    extends ConsumerState<ClinicalExtractionReviewScreen> {
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(_initializeData);
  }

  void _initializeData() {
    final notifier = ref.read(clinicalExtractionProvider.notifier);
    if (widget.extractionId != null && widget.extractionId!.isNotEmpty) {
      notifier.loadExtraction(widget.extractionId!).then((_) {
        final current = ref.read(clinicalExtractionProvider).currentExtraction;
        if (current?.patientNotes != null) {
          _notesController.text = current!.patientNotes!;
        }
      });
    } else if (widget.recordingId != null && widget.recordingId!.isNotEmpty) {
      notifier.extractClinicalHistory(widget.recordingId!).then((res) {
        if (res?.patientNotes != null) {
          _notesController.text = res!.patientNotes!;
        }
      });
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(clinicalExtractionProvider);
    final notifier = ref.read(clinicalExtractionProvider.notifier);
    final extraction = state.currentExtraction;
    final isBusy = state.isLoading || state.isExtracting;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(tr('Clinical Extraction Review')),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
        actions: [
          if (extraction != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: _buildStatusChip(extraction.reviewStatus)),
            ),
        ],
      ),
      body: isBusy
          ? _buildLoadingState(state.isExtracting)
          : state.errorMessage != null && extraction == null
              ? _buildErrorState(state.errorMessage!)
              : extraction == null
                  ? _buildEmptyState()
                  : _buildContent(context, state, notifier, extraction),
    );
  }

  Widget _buildLoadingState(bool isExtracting) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.medicalBlue),
            const SizedBox(height: 20),
            Text(
              isExtracting
                  ? 'Extracting clinical history with AI scribe...'
                  : 'Loading clinical extraction details...',
              style: AppStyles.heading3.copyWith(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Structuring symptoms, conditions, and medications from voice recording',
              style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.coralError),
            const SizedBox(height: 16),
            Text(tr('Unable to Load Extraction'), style: AppStyles.heading2),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _initializeData,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(tr('Retry')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.medicalBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No clinical extraction data available.',
          style: AppStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status) {
      case ReviewStatuses.patientConfirmed:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        label = 'Confirmed & Saved';
        icon = Icons.check_circle_rounded;
        break;
      case ReviewStatuses.patientEdited:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF1E40AF);
        label = 'Patient Edited';
        icon = Icons.edit_note_rounded;
        break;
      case ReviewStatuses.unreviewed:
      default:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = 'Unreviewed Draft';
        icon = Icons.pending_actions_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ClinicalExtractionState state,
    ClinicalExtractionNotifier notifier,
    ClinicalExtractionResponse extraction,
  ) {
    final data = state.activeData;
    final isConfirmed = extraction.isConfirmed;
    final canEdit = extraction.canEdit;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Clinical Safety Disclaimer Banner
          _buildSafetyBanner(isConfirmed),
          const SizedBox(height: 16),

          // Confirmed Staged Details Banner (if confirmed)
          if (isConfirmed) ...[
            _buildConfirmedInfoCard(extraction),
            const SizedBox(height: 16),
          ],

          // Update/Confirm Error Alerts (if any)
          if (state.updateError != null) ...[
            _buildAlertBanner(
              state.updateError!,
              isError: true,
              onDismiss: notifier.clearErrors,
            ),
            const SizedBox(height: 12),
          ],
          if (state.confirmError != null) ...[
            _buildAlertBanner(
              state.confirmError!,
              isError: true,
              onDismiss: notifier.clearErrors,
            ),
            const SizedBox(height: 12),
          ],

          // Chief Complaint Section
          _buildChiefComplaintCard(context, data.chiefComplaint, canEdit, notifier),
          const SizedBox(height: 16),

          // Symptoms Section
          _buildCategorySection<SymptomEntry>(
            title: tr('Reported Symptoms'),
            icon: Icons.sick_outlined,
            items: data.symptoms,
            canEdit: canEdit,
            onAdd: () => _showAddEditSymptomDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildSymptomTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Past Medical History Section
          _buildCategorySection<PastConditionEntry>(
            title: tr('Past Medical History'),
            icon: Icons.history_edu_rounded,
            items: data.pastMedicalHistory,
            canEdit: canEdit,
            onAdd: () => _showAddEditPastConditionDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildPastConditionTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Current Medications Section
          _buildCategorySection<MedicationEntry>(
            title: tr('Current Medications'),
            icon: Icons.medication_outlined,
            items: data.currentMedications,
            canEdit: canEdit,
            onAdd: () => _showAddEditMedicationDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildMedicationTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Known Allergies Section
          _buildCategorySection<AllergyEntry>(
            title: tr('Known Allergies'),
            icon: Icons.warning_amber_rounded,
            items: data.knownAllergies,
            canEdit: canEdit,
            onAdd: () => _showAddEditAllergyDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildAllergyTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Previous Surgeries Section
          _buildCategorySection<SurgeryEntry>(
            title: tr('Previous Surgeries'),
            icon: Icons.local_hospital_outlined,
            items: data.previousSurgeries,
            canEdit: canEdit,
            onAdd: () => _showAddEditSurgeryDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildSurgeryTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Family History Section
          _buildCategorySection<FamilyHistoryEntry>(
            title: tr('Family Medical History'),
            icon: Icons.groups_outlined,
            items: data.familyMedicalHistory,
            canEdit: canEdit,
            onAdd: () => _showAddEditFamilyHistoryDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildFamilyHistoryTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Lifestyle Section
          _buildCategorySection<LifestyleEntry>(
            title: tr('Lifestyle Factors'),
            icon: Icons.accessibility_new_rounded,
            items: data.relevantLifestyle,
            canEdit: canEdit,
            onAdd: () => _showAddEditLifestyleDialog(context, null, -1, notifier),
            itemBuilder: (entry, index) => _buildLifestyleTile(
              context,
              entry,
              index,
              canEdit,
              notifier,
            ),
          ),
          const SizedBox(height: 16),

          // Uncertainties / Contradictions (if any)
          if (data.uncertaintiesOrContradictions.isNotEmpty) ...[
            _buildUncertaintiesCard(data.uncertaintiesOrContradictions),
            const SizedBox(height: 16),
          ],

          // Patient Notes & Feedback Section
          _buildPatientNotesSection(canEdit, notifier),
          const SizedBox(height: 24),

          // Bottom Action Bar: Save Draft & Confirm Actions
          if (!isConfirmed) _buildBottomActions(context, state, notifier, extraction),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSafetyBanner(bool isConfirmed) {
    final bg = isConfirmed ? const Color(0xFFF0FDF4) : const Color(0xFFFEF3C7);
    final border = isConfirmed ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A);
    final iconColor = isConfirmed ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final textColor = isConfirmed ? const Color(0xFF166534) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isConfirmed ? Icons.verified_rounded : Icons.shield_outlined,
            size: 22,
            color: iconColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isConfirmed
                      ? 'Patient Confirmed Clinical Record'
                      : 'AI-Generated Clinical Intake Draft',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isConfirmed
                      ? 'This clinical information has been explicitly reviewed and confirmed by the patient and safely staged into medical history.'
                      : 'This is an automated extraction from your voice intake, NOT an official diagnosis. Please verify all items before confirming.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: textColor.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmedInfoCard(ClinicalExtractionResponse extraction) {
    final dateFormat = DateFormat('MMM dd, yyyy · hh:mm a');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF16A34A), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Added to Health Records',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                if (extraction.confirmedAt != null)
                  Text(
                    'Confirmed on ${dateFormat.format(extraction.confirmedAt!)}',
                    style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          ArogyavaniBadge.soapAi(),
        ],
      ),
    );
  }

  Widget _buildAlertBanner(
    String message, {
    required bool isError,
    VoidCallback? onDismiss,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 18,
            color: isError ? AppColors.coralError : const Color(0xFF166534),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: isError ? AppColors.coralError : const Color(0xFF166534),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  Widget _buildChiefComplaintCard(
    BuildContext context,
    String? complaint,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.priority_high_rounded, color: AppColors.medicalBlue, size: 20),
                  const SizedBox(width: 8),
                  Text(tr('Chief Complaint'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                ],
              ),
              if (canEdit)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.medicalBlue),
                  onPressed: () => _showEditChiefComplaintDialog(context, complaint, notifier),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            complaint != null && complaint.trim().isNotEmpty
                ? complaint
                : 'No primary complaint detected.',
            style: AppStyles.bodyMedium.copyWith(
              color: complaint != null ? AppColors.textPrimary : AppColors.textSecondary,
              fontStyle: complaint == null ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection<T>({
    required String title,
    required IconData icon,
    required List<T> items,
    required bool canEdit,
    required VoidCallback onAdd,
    required Widget Function(T item, int index) itemBuilder,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: AppColors.medicalBlue),
                    const SizedBox(width: 8),
                    Text(title, style: AppStyles.heading3.copyWith(fontSize: 15)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.secondarySurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${items.length}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (canEdit)
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(tr('Add')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.medicalBlue,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'None recorded in this intake.',
                style: AppStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, index) => itemBuilder(items[index], index),
            ),
        ],
      ),
    );
  }

  // --- Category Tiles ---

  Widget _buildSymptomTile(
    BuildContext context,
    SymptomEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.symptom, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.onset != null || entry.duration != null || entry.severity != null)
            Text(
              [
                if (entry.severity != null) 'Severity: ${entry.severity}',
                if (entry.onset != null) 'Onset: ${entry.onset}',
                if (entry.duration != null) 'Duration: ${entry.duration}',
              ].join(' · '),
              style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          if (entry.notes != null && entry.notes!.isNotEmpty)
            Text(entry.notes!, style: AppStyles.bodySmall),
        ],
      ),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditSymptomDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeSymptom(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildPastConditionTile(
    BuildContext context,
    PastConditionEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.condition, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.onsetOrYear != null)
            Text('Since: ${entry.onsetOrYear}', style: AppStyles.bodySmall),
          if (entry.notes != null && entry.notes!.isNotEmpty)
            Text(entry.notes!, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
        ],
      ),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditPastConditionDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removePastCondition(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildMedicationTile(
    BuildContext context,
    MedicationEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.medicationName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              if (entry.dosage != null) entry.dosage,
              if (entry.frequency != null) entry.frequency,
              if (entry.purpose != null) 'Purpose: ${entry.purpose}',
            ].where((e) => e != null && e.isNotEmpty).join(' · '),
            style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditMedicationDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeMedication(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildAllergyTile(
    BuildContext context,
    AllergyEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.allergen, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        [
          if (entry.severity != null) 'Severity: ${entry.severity}',
          if (entry.reaction != null) 'Reaction: ${entry.reaction}',
        ].join(' · '),
        style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
      ),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditAllergyDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeAllergy(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildSurgeryTile(
    BuildContext context,
    SurgeryEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.procedure, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.approximateDate != null)
            Text('Date/Year: ${entry.approximateDate}', style: AppStyles.bodySmall),
          if (entry.notes != null)
            Text(entry.notes!, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
        ],
      ),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditSurgeryDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeSurgery(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildFamilyHistoryTile(
    BuildContext context,
    FamilyHistoryEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text('${entry.relation}: ${entry.condition}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: entry.notes != null ? Text(entry.notes!, style: AppStyles.bodySmall) : null,
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditFamilyHistoryDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeFamilyHistory(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildLifestyleTile(
    BuildContext context,
    LifestyleEntry entry,
    int index,
    bool canEdit,
    ClinicalExtractionNotifier notifier,
  ) {
    return ListTile(
      dense: true,
      title: Text(entry.category, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(entry.description, style: AppStyles.bodySmall),
      trailing: canEdit
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  onPressed: () => _showAddEditLifestyleDialog(context, entry, index, notifier),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.coralError),
                  onPressed: () => notifier.removeLifestyle(index),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildUncertaintiesCard(List<String> uncertainties) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.help_outline_rounded, size: 20, color: Color(0xFFD97706)),
              const SizedBox(width: 8),
              Text(
                'AI Ambiguities & Inquiries',
                style: AppStyles.heading3.copyWith(
                  fontSize: 15,
                  color: const Color(0xFF92400E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...uncertainties.map(
            (u) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      u,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF78350F), height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientNotesSection(bool canEdit, ClinicalExtractionNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Patient Notes & Clarifications',
            style: AppStyles.heading3.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            'Add any notes or context you wish to share with your healthcare provider.',
            style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            enabled: canEdit,
            maxLines: 3,
            onChanged: (val) => notifier.updatePatientNotes(val),
            decoration: InputDecoration(
              hintText: tr('Enter commentary or clarifications here...'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borderSubtle),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    ClinicalExtractionState state,
    ClinicalExtractionNotifier notifier,
    ClinicalExtractionResponse extraction,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Save Draft Button
        OutlinedButton.icon(
          onPressed: state.isUpdating
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await notifier.saveDraft();
                  if (mounted && ok) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(tr('Draft changes saved successfully.')),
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
          label: Text(state.isUpdating ? 'Saving Draft...' : 'Save Draft Edits'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),

        // Confirm & Add to Health Records Button
        FilledButton.icon(
          onPressed: state.isConfirming
              ? null
              : () => _showConfirmationModal(context, extraction, notifier),
          icon: state.isConfirming
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline),
          label: Text(
            state.isConfirming
                ? 'Confirming & Staging...'
                : 'Confirm & Add to Health Records',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.medicalBlue,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  // --- Confirmation Dialog ---

  void _showConfirmationModal(
    BuildContext context,
    ClinicalExtractionResponse extraction,
    ClinicalExtractionNotifier notifier,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.verified_outlined, color: AppColors.medicalBlue),
            SizedBox(width: 8),
            Text(tr('Confirm Clinical Intake')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Are you sure you want to confirm this clinical information?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 10),
            Text(
              '• Reviewed items will be recorded into your verified health history.\n'
              '• Pre-existing medical records will NOT be overwritten.\n'
              '• Once confirmed, further changes cannot be made to this intake draft.',
              style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Review More')),
          ),
          FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(dialogContext);
              final result = await notifier.confirmExtraction(extraction.id);
              if (mounted && result != null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Confirmed! ${result.stagedRecordsCount} clinical entries staged into your medical history.',
                    ),
                    backgroundColor: const Color(0xFF166534),
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.medicalBlue),
            child: Text(tr('Confirm & Record')),
          ),
        ],
      ),
    );
  }

  // --- Modal Edit Dialogs ---

  void _showEditChiefComplaintDialog(
    BuildContext context,
    String? current,
    ClinicalExtractionNotifier notifier,
  ) {
    final controller = TextEditingController(text: current ?? '');
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(tr('Edit Chief Complaint')),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: tr('e.g. Fever and dry cough for 3 days'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              notifier.updateChiefComplaint(controller.text.trim());
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditSymptomDialog(
    BuildContext context,
    SymptomEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final symptomCtrl = TextEditingController(text: current?.symptom ?? '');
    final severityCtrl = TextEditingController(text: current?.severity ?? '');
    final onsetCtrl = TextEditingController(text: current?.onset ?? '');
    final durationCtrl = TextEditingController(text: current?.duration ?? '');
    final notesCtrl = TextEditingController(text: current?.notes ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Symptom' : 'Edit Symptom'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: symptomCtrl,
                decoration: InputDecoration(labelText: tr('Symptom *')),
              ),
              TextField(
                controller: severityCtrl,
                decoration: InputDecoration(labelText: tr('Severity (e.g. Mild, Moderate)')),
              ),
              TextField(
                controller: onsetCtrl,
                decoration: InputDecoration(labelText: tr('Onset (e.g. 2 days ago)')),
              ),
              TextField(
                controller: durationCtrl,
                decoration: InputDecoration(labelText: tr('Duration (e.g. Ongoing)')),
              ),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(labelText: tr('Notes')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final text = symptomCtrl.text.trim();
              if (text.isEmpty) return;
              final entry = SymptomEntry(
                symptom: text,
                severity: severityCtrl.text.trim().isEmpty ? null : severityCtrl.text.trim(),
                onset: onsetCtrl.text.trim().isEmpty ? null : onsetCtrl.text.trim(),
                duration: durationCtrl.text.trim().isEmpty ? null : durationCtrl.text.trim(),
                notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updateSymptom(index, entry);
              } else {
                notifier.addSymptom(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditPastConditionDialog(
    BuildContext context,
    PastConditionEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final condCtrl = TextEditingController(text: current?.condition ?? '');
    final onsetCtrl = TextEditingController(text: current?.onsetOrYear ?? '');
    final notesCtrl = TextEditingController(text: current?.notes ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Past Condition' : 'Edit Past Condition'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: condCtrl,
                decoration: InputDecoration(labelText: tr('Condition *')),
              ),
              TextField(
                controller: onsetCtrl,
                decoration: InputDecoration(labelText: tr('Onset or Year (e.g. 2018)')),
              ),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(labelText: tr('Notes')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final text = condCtrl.text.trim();
              if (text.isEmpty) return;
              final entry = PastConditionEntry(
                condition: text,
                onsetOrYear: onsetCtrl.text.trim().isEmpty ? null : onsetCtrl.text.trim(),
                notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updatePastCondition(index, entry);
              } else {
                notifier.addPastCondition(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditMedicationDialog(
    BuildContext context,
    MedicationEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final nameCtrl = TextEditingController(text: current?.medicationName ?? '');
    final dosageCtrl = TextEditingController(text: current?.dosage ?? '');
    final freqCtrl = TextEditingController(text: current?.frequency ?? '');
    final purposeCtrl = TextEditingController(text: current?.purpose ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Medication' : 'Edit Medication'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: tr('Medication Name *')),
              ),
              TextField(
                controller: dosageCtrl,
                decoration: InputDecoration(labelText: tr('Dosage (e.g. 500mg)')),
              ),
              TextField(
                controller: freqCtrl,
                decoration: InputDecoration(labelText: tr('Frequency (e.g. Twice daily)')),
              ),
              TextField(
                controller: purposeCtrl,
                decoration: InputDecoration(labelText: tr('Purpose (e.g. Blood pressure)')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final text = nameCtrl.text.trim();
              if (text.isEmpty) return;
              final entry = MedicationEntry(
                medicationName: text,
                dosage: dosageCtrl.text.trim().isEmpty ? null : dosageCtrl.text.trim(),
                frequency: freqCtrl.text.trim().isEmpty ? null : freqCtrl.text.trim(),
                purpose: purposeCtrl.text.trim().isEmpty ? null : purposeCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updateMedication(index, entry);
              } else {
                notifier.addMedication(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditAllergyDialog(
    BuildContext context,
    AllergyEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final allergenCtrl = TextEditingController(text: current?.allergen ?? '');
    final reactionCtrl = TextEditingController(text: current?.reaction ?? '');
    final severityCtrl = TextEditingController(text: current?.severity ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Allergy' : 'Edit Allergy'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: allergenCtrl,
                decoration: InputDecoration(labelText: tr('Allergen *')),
              ),
              TextField(
                controller: reactionCtrl,
                decoration: InputDecoration(labelText: tr('Reaction (e.g. Rash, Hives)')),
              ),
              TextField(
                controller: severityCtrl,
                decoration: InputDecoration(labelText: tr('Severity (e.g. Mild, Severe)')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final text = allergenCtrl.text.trim();
              if (text.isEmpty) return;
              final entry = AllergyEntry(
                allergen: text,
                reaction: reactionCtrl.text.trim().isEmpty ? null : reactionCtrl.text.trim(),
                severity: severityCtrl.text.trim().isEmpty ? null : severityCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updateAllergy(index, entry);
              } else {
                notifier.addAllergy(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditSurgeryDialog(
    BuildContext context,
    SurgeryEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final procCtrl = TextEditingController(text: current?.procedure ?? '');
    final dateCtrl = TextEditingController(text: current?.approximateDate ?? '');
    final notesCtrl = TextEditingController(text: current?.notes ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Surgery' : 'Edit Surgery'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: procCtrl,
                decoration: InputDecoration(labelText: tr('Procedure *')),
              ),
              TextField(
                controller: dateCtrl,
                decoration: InputDecoration(labelText: tr('Approximate Date / Year')),
              ),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(labelText: tr('Notes')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final text = procCtrl.text.trim();
              if (text.isEmpty) return;
              final entry = SurgeryEntry(
                procedure: text,
                approximateDate: dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim(),
                notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updateSurgery(index, entry);
              } else {
                notifier.addSurgery(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditFamilyHistoryDialog(
    BuildContext context,
    FamilyHistoryEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final relCtrl = TextEditingController(text: current?.relation ?? '');
    final condCtrl = TextEditingController(text: current?.condition ?? '');
    final notesCtrl = TextEditingController(text: current?.notes ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Family History' : 'Edit Family History'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: relCtrl,
                decoration: InputDecoration(labelText: tr('Relation * (e.g. Father, Mother)')),
              ),
              TextField(
                controller: condCtrl,
                decoration: InputDecoration(labelText: tr('Condition * (e.g. Hypertension)')),
              ),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(labelText: tr('Notes')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final rel = relCtrl.text.trim();
              final cond = condCtrl.text.trim();
              if (rel.isEmpty || cond.isEmpty) return;
              final entry = FamilyHistoryEntry(
                relation: rel,
                condition: cond,
                notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
              );
              if (index >= 0) {
                notifier.updateFamilyHistory(index, entry);
              } else {
                notifier.addFamilyHistory(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddEditLifestyleDialog(
    BuildContext context,
    LifestyleEntry? current,
    int index,
    ClinicalExtractionNotifier notifier,
  ) {
    final catCtrl = TextEditingController(text: current?.category ?? '');
    final descCtrl = TextEditingController(text: current?.description ?? '');

    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(current == null ? 'Add Lifestyle Factor' : 'Edit Lifestyle Factor'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: catCtrl,
                decoration: InputDecoration(labelText: tr('Category * (e.g. Diet, Smoking)')),
              ),
              TextField(
                controller: descCtrl,
                decoration: InputDecoration(labelText: tr('Description * (e.g. Non-smoker)')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final cat = catCtrl.text.trim();
              final desc = descCtrl.text.trim();
              if (cat.isEmpty || desc.isEmpty) return;
              final entry = LifestyleEntry(
                category: cat,
                description: desc,
              );
              if (index >= 0) {
                notifier.updateLifestyle(index, entry);
              } else {
                notifier.addLifestyle(entry);
              }
              Navigator.pop(dCtx);
            },
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
  }
}
