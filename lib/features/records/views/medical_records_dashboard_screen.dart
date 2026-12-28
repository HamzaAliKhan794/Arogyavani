import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/global_state_views.dart';
import '../../../core/widgets/security_lock_footer.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/providers/family_profiles_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/medical_record_model.dart';
import '../providers/appointments_reminders_provider.dart';
import '../providers/medical_records_provider.dart';
import '../providers/unified_timeline_provider.dart';
import '../widgets/appointments_reminders_sheet.dart';
import '../widgets/document_item_card.dart';
import '../widgets/lab_report_card.dart';
import '../widgets/opd_visit_card.dart';
import '../widgets/prescription_card.dart';
import '../widgets/record_category_tabs.dart';
import '../widgets/unified_timeline_view.dart';

class MedicalRecordsDashboardScreen extends ConsumerWidget {
  const MedicalRecordsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(medicalRecordsProvider);
    final notifier = ref.read(medicalRecordsProvider.notifier);
    final authState = ref.watch(authProvider);
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);

    // In real auth mode, if documents have not been loaded yet, trigger load
    if (!state.isMock &&
        authState.isAuthenticated &&
        state.apiDocuments.isEmpty &&
        !state.isLoadingDocuments &&
        state.documentsError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(medicalRecordsProvider.notifier).loadDocuments();
      });
    }

    // Calculate category counts
    final apptCount = ref.watch(appointmentsRemindersProvider).appointments.length;
    final cloudTimelineCount = ref.watch(unifiedTimelineProvider).events.length;
    final totalRecordsCount = state.opdVisits.length +
        state.labReports.length +
        state.prescriptions.length +
        state.uploadedDocuments.length;
    final timelineCount = cloudTimelineCount > (totalRecordsCount + apptCount)
        ? cloudTimelineCount
        : (totalRecordsCount + apptCount);
    final Map<String, int> counts = <String, int>{
      'Timeline': timelineCount,
      'All': totalRecordsCount,
      'OPD Visits': state.opdVisits.length,
      'Lab Reports': state.labReports.length,
      'Prescriptions': state.prescriptions.length,
      'Uploaded Docs': state.uploadedDocuments.length,
    };

    // Filter items according to search query and selected category
    final query = state.searchQuery.toLowerCase();

    final filteredVisits = state.opdVisits.where((v) {
      if (query.isEmpty) return true;
      return v.doctorName.toLowerCase().contains(query) ||
          v.diagnosis.toLowerCase().contains(query) ||
          v.tokenNumber.toLowerCase().contains(query);
    }).toList();

    final filteredLabs = state.labReports.where((l) {
      if (query.isEmpty) return true;
      return l.testName.toLowerCase().contains(query) ||
          l.labName.toLowerCase().contains(query) ||
          l.testCategory.toLowerCase().contains(query);
    }).toList();

    final filteredPrescriptions = state.prescriptions.where((p) {
      if (query.isEmpty) return true;
      return p.doctorName.toLowerCase().contains(query) ||
          p.diagnosis.toLowerCase().contains(query) ||
          p.clinicName.toLowerCase().contains(query);
    }).toList();

    final filteredDocuments = state.uploadedDocuments.where((d) {
      if (query.isEmpty) return true;
      return d.title.toLowerCase().contains(query) ||
          d.doctorOrLab.toLowerCase().contains(query) ||
          d.tags.any((t) => t.toLowerCase().contains(query));
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.patientDashboard),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.medicalRecordsTitle, style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'MediAssist ${tr('Health Vault')} · ${counts['All']} ${tr('Records')}',
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Appointments & Reminders'),
            icon: const Icon(Icons.event_note_rounded, color: AppColors.primaryTeal),
            onPressed: () => showAppointmentsRemindersSheet(context, initialTab: 0),
          ),
          IconButton(
            tooltip: tr('Share with Doctor'),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.medicalBlue),
            onPressed: () => context.push(AppRoutes.doctorQr),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar & Filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: TextField(
                onChanged: notifier.setSearchQuery,
                decoration: InputDecoration(
                  hintText: tr('Search visits, tests, doctors, medications...'),
                  hintStyle: AppStyles.bodySmall.copyWith(color: AppColors.textMuted),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                  suffixIcon: state.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () => notifier.setSearchQuery(''),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  fillColor: Colors.white,
                ),
              ),
            ),

            // Quick Action Buttons Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => context.push(AppRoutes.medicalDocumentUpload),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(l10n.uploadDocument),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryTeal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.doctorQr),
                      icon: const Icon(Icons.qr_code_rounded, size: 18),
                      label: Text(tr('Doctor QR')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.medicalBlue,
                        side: const BorderSide(color: AppColors.medicalBlue, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Horizontal Category Tabs
            RecordCategoryTabs(
              selectedCategory: state.selectedCategory,
              onSelect: notifier.setSelectedCategory,
              counts: counts,
            ),
            const SizedBox(height: 12),

            // Records List View
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  // Unified Chronological Timeline
                  if (state.selectedCategory == 'Timeline') ...[
                    UnifiedTimelineView(
                      searchQuery: state.searchQuery,
                      onOpenLab: (l) => _showLabDetailsModal(context, l),
                      onOpenRx: (p) => _showRxSlipModal(context, p),
                      onOpenDoc: (d) => _showDocumentPreviewModal(context, d),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Section: OPD Visits
                  if (state.selectedCategory == 'All' || state.selectedCategory == 'OPD Visits') ...[
                    if (filteredVisits.isNotEmpty) ...[
                      _SectionHeader(
                        title: tr('OPD Consultations'),
                        count: filteredVisits.length,
                        onViewAll: () => context.push(AppRoutes.opdVisitsHistory),
                      ),
                      const SizedBox(height: 8),
                      ...filteredVisits.map((v) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: OpdVisitCard(
                              visit: v,
                              onViewSoap: () => context.push(AppRoutes.clinicalReport),
                              onViewPrescription: () => notifier.setSelectedCategory('Prescriptions'),
                            ),
                          )),
                      const SizedBox(height: 8),
                    ],
                  ],

                  // Section: Lab Reports
                  if (state.selectedCategory == 'All' || state.selectedCategory == 'Lab Reports') ...[
                    if (filteredLabs.isNotEmpty) ...[
                      _SectionHeader(
                        title: tr('Lab & Diagnostic Reports'),
                        count: filteredLabs.length,
                        onViewAll: () => context.push(AppRoutes.labReports),
                      ),
                      const SizedBox(height: 8),
                      ...filteredLabs.map((l) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: LabReportCard(
                              report: l,
                              onViewDetails: () => _showLabDetailsModal(context, l),
                              onDownload: () => _showDownloadToast(context, l.testName),
                            ),
                          )),
                      const SizedBox(height: 8),
                    ],
                  ],

                  // Section: Prescriptions
                  if (state.selectedCategory == 'All' || state.selectedCategory == 'Prescriptions') ...[
                    if (filteredPrescriptions.isNotEmpty) ...[
                      _SectionHeader(
                        title: tr('Digital Prescriptions'),
                        count: filteredPrescriptions.length,
                        onViewAll: () => context.push(AppRoutes.prescriptionRecords),
                      ),
                      const SizedBox(height: 8),
                      ...filteredPrescriptions.map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PrescriptionCard(
                              prescription: p,
                              onViewDetails: () => _showRxSlipModal(context, p),
                              onSetReminder: () async {
                                if (p.medications.isEmpty) return;
                                final med = p.medications.first;
                                await ref.read(appointmentsRemindersProvider.notifier).addReminder(
                                      familyMemberId: ref.read(familyProfilesProvider).activeMemberId,
                                      medicineName: med.name,
                                      dosage: med.dosage,
                                      notes: 'From ${p.doctorName} · ${med.duration}',
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${tr('Medicine reminder added for')} "${med.name}"'),
                                    backgroundColor: AppColors.primaryTeal,
                                    duration: const Duration(seconds: 3),
                                    action: SnackBarAction(
                                      label: tr('View'),
                                      textColor: Colors.white,
                                      onPressed: () => showAppointmentsRemindersSheet(context, initialTab: 1),
                                    ),
                                  ),
                                );
                              },
                            ),
                          )),
                      const SizedBox(height: 8),
                    ],
                  ],

                  // Section: Uploaded Documents
                  if (state.selectedCategory == 'All' || state.selectedCategory == 'Uploaded Docs') ...[
                    if (state.isLoadingDocuments && filteredDocuments.isEmpty) ...[
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    ] else if (state.documentsError != null && filteredDocuments.isEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: ArogyavaniErrorView(
                          message: state.documentsError!,
                          onRetry: () => notifier.loadDocuments(),
                        ),
                      ),
                    ] else if (filteredDocuments.isNotEmpty) ...[
                      _SectionHeader(
                        title: tr('Uploaded Documents & Scans'),
                        count: filteredDocuments.length,
                        onViewAll: null,
                      ),
                      const SizedBox(height: 8),
                      ...filteredDocuments.map((d) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DocumentItemCard(
                              document: d,
                              onPreview: () => _showDocumentPreviewModal(context, d),
                              onDownload: () => _handleDownload(context, ref, d),
                              onDelete: () => _confirmDeleteDocument(context, ref, d),
                            ),
                          )),
                    ] else if (state.selectedCategory == 'Uploaded Docs') ...[
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: ArogyavaniEmptyState(
                          icon: Icons.folder_open_rounded,
                          title: tr('No Documents Uploaded Yet'),
                          description:
                              'Upload your lab reports, prescriptions, or imaging scans to keep them encrypted and accessible anytime.',
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 16),
                  const SecurityLockFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLabDetailsModal(BuildContext context, dynamic lab) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 18),
            Text(lab.testName, style: AppStyles.heading2.copyWith(fontSize: 18)),
            Text('${lab.testCategory} · ${lab.labName}', style: AppStyles.bodySmall),
            const SizedBox(height: 16),
            Text(tr('Clinical Interpretation:'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(lab.resultSummary, style: AppStyles.bodySmall.copyWith(height: 1.4)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.check_rounded),
              label: Text(tr('Close')),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.medicalBlue,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRxSlipModal(BuildContext context, dynamic rx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 18),
            Text(tr('Prescription Details'), style: AppStyles.heading2.copyWith(fontSize: 18)),
            Text('${rx.doctorName} · Reg: ${rx.doctorRegistrationNo}', style: AppStyles.bodySmall),
            const SizedBox(height: 16),
            Text('Diagnosis: ${rx.diagnosis}', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            Text('Medications (${rx.medications.length}):', style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            ...rx.medications.map((m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('• ${m.name} - ${m.dosage} (${m.frequency}) for ${m.duration}', style: AppStyles.bodySmall),
                )),
            const SizedBox(height: 20),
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
        ),
      ),
    );
  }

  void _showDocumentPreviewModal(BuildContext context, dynamic doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 18),
            Text(doc.title, style: AppStyles.heading2.copyWith(fontSize: 18)),
            Text('${doc.category.label} · ${doc.fileSize} · ${doc.fileType}', style: AppStyles.bodySmall),
            const SizedBox(height: 16),
            Container(
              height: 140,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      doc.fileType == 'PDF' ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
                      size: 40,
                      color: AppColors.medicalBlue,
                    ),
                    const SizedBox(height: 8),
                    Text(tr('Document Preview Rendered'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                    Text('Notes: ${doc.notes ?? "No extra notes"}', style: AppStyles.bodySmall.copyWith(fontSize: 11)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.medicalBlue,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(tr('Close Preview')),
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloadToast(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading "$title" for offline viewing...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleDownload(BuildContext context, WidgetRef ref, MedicalDocument doc) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Requesting secure download link for "${doc.title}"...'),
        duration: const Duration(seconds: 2),
      ),
    );

    final download = await ref.read(medicalRecordsProvider.notifier).getDownloadUrl(doc.id);
    if (!context.mounted) return;

    if (download != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Signed download link ready (valid for ${download.expiresInSeconds ~/ 60} mins)'),
          backgroundColor: AppColors.emeraldSuccess,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      final error = ref.read(medicalRecordsProvider).documentsError ?? 'Failed to generate download link.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.coralError,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _confirmDeleteDocument(BuildContext context, WidgetRef ref, MedicalDocument doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline_rounded, color: AppColors.coralError, size: 20),
            ),
            const SizedBox(width: 12),
            Text(tr('Delete Document'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently delete "${doc.title}" from your MediAssist Health Vault? This action cannot be undone.',
          style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.coralError,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await ref.read(medicalRecordsProvider.notifier).deleteDocument(doc.id);
      if (!context.mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${doc.title}" deleted successfully.'),
            backgroundColor: AppColors.emeraldSuccess,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        final error = ref.read(medicalRecordsProvider).deleteError ?? 'Failed to delete document.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.coralError,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final VoidCallback? onViewAll;

  const _SectionHeader({
    required this.title,
    required this.count,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: AppStyles.heading3.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.medicalBlue),
              ),
            ),
          ],
        ),
        if (onViewAll != null)
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)),
            child: Text(tr('View All'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}
