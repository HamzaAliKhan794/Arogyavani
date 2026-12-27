import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../providers/doctor_provider.dart';

import '../../../core/constants/app_localizations.dart';
/// Screen rendering structured clinical records accessible under a specific active share grant.
class DoctorSharedRecordDetailScreen extends ConsumerStatefulWidget {
  final String shareId;

  const DoctorSharedRecordDetailScreen({
    super.key,
    required this.shareId,
  });

  @override
  ConsumerState<DoctorSharedRecordDetailScreen> createState() =>
      _DoctorSharedRecordDetailScreenState();
}

class _DoctorSharedRecordDetailScreenState
    extends ConsumerState<DoctorSharedRecordDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(doctorProvider.notifier).loadSharedRecordDetail(widget.shareId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorProvider);
    final detail = state.selectedRecordDetail;
    final isLoading = state.isLoadingDetail;
    final error = state.detailError;

    final isExpired = detail?.isSessionExpired ?? false;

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
            Text(tr('Shared Clinical Record'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'Authorized Patient Clinical History',
              style: AppStyles.bodySmall.copyWith(
                color: AppColors.medicalBlue,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.medicalBlue))
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppColors.coralError, size: 48),
                          const SizedBox(height: 12),
                          Text(error, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.coralError)),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () => ref.read(doctorProvider.notifier).loadSharedRecordDetail(widget.shareId),
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(tr('Retry')),
                          ),
                        ],
                      ),
                    ),
                  )
                : detail == null
                    ? Center(child: Text(tr('No record details found.')))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Session Status Banner
                            if (isExpired)
                              Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFFECACA)),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.timer_off_outlined, color: AppColors.coralError, size: 20),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Session Expired: The 24-hour consultation session for this record grant has lapsed.',
                                        style: TextStyle(fontSize: 12, color: AppColors.coralError, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFA7F3D0)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.verified_user_rounded, color: AppColors.emeraldSuccess, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Authorized by Patient · Scope: ${detail.shareScope.replaceAll('_', ' ').toUpperCase()}',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.emeraldSuccess),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Patient Profile Card
                            if (detail.patientProfile != null) ...[
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                                  boxShadow: AppStyles.cardShadow,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: AppColors.medicalBlueSoft,
                                      child: Text(
                                        (detail.patientProfile!['full_name'] as String? ?? 'P')[0].toUpperCase(),
                                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.medicalBlue),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            detail.patientProfile!['full_name'] as String? ?? 'Patient',
                                            style: AppStyles.heading2.copyWith(fontSize: 17),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${detail.patientProfile!['gender'] ?? 'N/A'} · Blood: ${detail.patientProfile!['blood_group'] ?? 'N/A'}',
                                            style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Clinical Summaries Section
                            if (detail.clinicalSummaries != null && detail.clinicalSummaries!.isNotEmpty) ...[
                              Text(tr('AI Clinical Summaries:'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                              const SizedBox(height: 8),
                              ...detail.clinicalSummaries!.map((s) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s['chief_complaint'] as String? ?? 'Clinical Summary',
                                          style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        if (s['assessment'] != null) ...[
                                          const SizedBox(height: 4),
                                          Text('Assessment: ${s['assessment']}', style: AppStyles.bodySmall),
                                        ],
                                        if (s['plan'] != null) ...[
                                          const SizedBox(height: 4),
                                          Text('Plan: ${s['plan']}', style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                                        ],
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 16),
                            ],

                            // Medical History Section
                            if (detail.medicalHistory != null && detail.medicalHistory!.isNotEmpty) ...[
                              Text(tr('Medical History:'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                              const SizedBox(height: 8),
                              ...detail.medicalHistory!.map((h) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.shield_outlined, size: 18, color: AppColors.medicalBlue),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            h['title'] as String? ?? 'Condition',
                                            style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 16),
                            ],

                            // Prescriptions Section
                            if (detail.prescriptions != null && detail.prescriptions!.isNotEmpty) ...[
                              Text(tr('Active Prescriptions:'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                              const SizedBox(height: 8),
                              ...detail.prescriptions!.map((rx) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.medication_outlined, size: 18, color: AppColors.emeraldSuccess),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                rx['medication_name'] as String? ?? 'Prescription',
                                                style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                                              ),
                                              if (rx['frequency'] != null)
                                                Text(rx['frequency'] as String, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 16),
                            ],

                            // Lab Reports Section
                            if (detail.labReports != null && detail.labReports!.isNotEmpty) ...[
                              Text(tr('Lab Reports:'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                              const SizedBox(height: 8),
                              ...detail.labReports!.map((lab) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.biotech_outlined, size: 18, color: AppColors.medicalBlue),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            lab['test_name'] as String? ?? 'Lab Report',
                                            style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 16),
                            ],

                            // Documents Section
                            if (detail.documents != null && detail.documents!.isNotEmpty) ...[
                              Text(tr('Medical Documents:'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                              const SizedBox(height: 8),
                              ...detail.documents!.map((doc) => Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.borderSubtle),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.folder_open_rounded, size: 18, color: AppColors.medicalBlue),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            doc['title'] as String? ?? 'Document',
                                            style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 16),
                            ],

                            // Read-only DPDP notice
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textMuted),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Read-Only Clinical Session: Patient medical records are strictly protected under India DPDP Act guidelines and cannot be modified.',
                                      style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
      ),
    );
  }
}
