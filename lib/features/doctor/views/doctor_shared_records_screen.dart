import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../models/doctor_models.dart';
import '../providers/doctor_provider.dart';
import 'doctor_shared_record_detail_screen.dart';

import '../../../core/constants/app_localizations.dart';
/// Screen displaying active patient clinical records shared with the doctor.
class DoctorSharedRecordsScreen extends ConsumerStatefulWidget {
  const DoctorSharedRecordsScreen({super.key});

  @override
  ConsumerState<DoctorSharedRecordsScreen> createState() => _DoctorSharedRecordsScreenState();
}

class _DoctorSharedRecordsScreenState extends ConsumerState<DoctorSharedRecordsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(doctorProvider.notifier).loadSharedRecords();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorProvider);
    final isVerified = state.isDoctorVerified;
    final verificationStatus = state.profile?.verificationStatus ??
        state.verificationStatus?.verificationStatus ??
        DoctorVerificationStatuses.verified;
    final timeFormat = DateFormat('hh:mm a');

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
            Text(tr('Shared Patient Records'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'Active DPDP Clinic Consultation Grants',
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
            tooltip: tr('Refresh'),
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(doctorProvider.notifier).loadSharedRecords(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(doctorProvider.notifier).loadSharedRecords(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Unverified warning if applicable
                if (!isVerified)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.gpp_bad_rounded, color: AppColors.coralError, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Access Restricted (${DoctorVerificationStatuses.toDisplayLabel(verificationStatus)})',
                                style: AppStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.coralError,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Council credentials must be verified before accessing patient health records under the DPDP Act.',
                                style: AppStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Error State
                if (state.sharedRecordsError != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: AppColors.coralError, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.sharedRecordsError!,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.coralError),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Loading State
                if (state.isLoadingSharedRecords && state.sharedRecords.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.medicalBlue),
                    ),
                  )
                else if (state.sharedRecords.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.borderSubtle),
                      boxShadow: AppStyles.cardShadow,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.qr_code_scanner_rounded, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          'No Active Shared Records',
                          style: AppStyles.heading3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Scan a patient\'s QR consultation pass at the desk to unlock their authorized health history.',
                          textAlign: TextAlign.center,
                          style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
                        ),
                      ],
                    ),
                  )
                else
                  ...state.sharedRecords.map((record) {
                    final isExpired = record.isSessionExpired;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isExpired ? const Color(0xFFFECACA) : AppColors.borderSubtle,
                          width: 1.2,
                        ),
                        boxShadow: AppStyles.cardShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: isExpired
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => DoctorSharedRecordDetailScreen(
                                        shareId: record.shareId,
                                      ),
                                    ),
                                  );
                                },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Patient: ${record.patientId.substring(0, 8)}...',
                                        style: AppStyles.heading3.copyWith(fontSize: 15),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isExpired
                                            ? const Color(0xFFFEE2E2)
                                            : const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        isExpired ? 'Session Expired' : 'Active 24h Session',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isExpired
                                              ? AppColors.coralError
                                              : AppColors.medicalBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Scope: ${record.shareScope.replaceAll('_', ' ').toUpperCase()}',
                                  style: AppStyles.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.timer_outlined, size: 14, color: AppColors.textMuted),
                                        const SizedBox(width: 4),
                                        Text(
                                          isExpired
                                              ? 'Expired'
                                              : '${record.formattedSessionTime} remaining',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isExpired
                                                ? AppColors.coralError
                                                : AppColors.emeraldSuccess,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (record.redeemedAt != null)
                                      Text(
                                        'Redeemed at ${timeFormat.format(record.redeemedAt!)}',
                                        style: AppStyles.bodySmall.copyWith(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
