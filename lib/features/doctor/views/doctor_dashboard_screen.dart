import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../../core/widgets/arogyavani_badge.dart';
import '../../../core/widgets/arogyavani_card.dart';
import '../../../core/widgets/global_state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../clinical_summary/providers/clinical_report_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../records/providers/medical_records_provider.dart';
import '../models/doctor_models.dart';
import '../providers/doctor_provider.dart';

class DoctorDashboardScreen extends ConsumerStatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  ConsumerState<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends ConsumerState<DoctorDashboardScreen> {
  int _pilotSummariesReviewed = 0;

  @override
  void initState() {
    super.initState();
    _loadPilotMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(doctorProvider.notifier).loadProfile();
      ref.read(doctorProvider.notifier).loadVerificationStatus();
      ref.read(doctorProvider.notifier).loadSharedRecords();
    });
  }

  void _loadPilotMetrics() {
    final raw = LocalStorageBridge.load('pilot_metrics');
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        _pilotSummariesReviewed = (m['summaries_reviewed'] as num?)?.toInt() ?? 0;
      } catch (_) {}
    }
  }

  void _recordPilotSummaryReview() {
    setState(() => _pilotSummariesReviewed += 1);
    LocalStorageBridge.save(
      'pilot_metrics',
      jsonEncode({
        'summaries_reviewed': _pilotSummariesReviewed,
        'minutes_saved': (_pilotSummariesReviewed * 4.5).round(),
        'updated_at': DateTime.now().toIso8601String(),
      }),
    );
  }

  void _showPhoneOtpLookupDialog(BuildContext context) {
    final phoneCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    String? generatedOtp;
    String? backendShareId;
    bool otpRequested = false;
    bool isBusy = false;
    String? errorMsg;

    final authState = ref.read(authProvider);
    final useRealBackend = !ApiConfig.isMockAuthEnabled && authState.isAuthenticated;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.phone_android_rounded, color: AppColors.medicalBlue),
                const SizedBox(width: 8),
                Text(tr('Lookup Patient by Phone'), style: AppStyles.heading3.copyWith(fontSize: 16)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!otpRequested) ...[
                  Text(
                    'Enter the patient\'s 10-digit registered mobile number to request a one-time access code.',
                    style: AppStyles.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: InputDecoration(
                      prefixText: '+91 ',
                      labelText: tr('Patient Mobile Number'),
                      counterText: '',
                    ),
                  ),
                ] else ...[
                  if (generatedOtp != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF59E0B)),
                      ),
                      child: Text(
                        '${useRealBackend ? "Dev Test OTP" : "Local Mode Test OTP (no SMS provider configured)"}: $generatedOtp',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: tr('Enter 6-Digit OTP'),
                      counterText: '',
                    ),
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(errorMsg!, style: const TextStyle(fontSize: 12, color: AppColors.coralError, fontWeight: FontWeight.w600)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isBusy ? null : () => Navigator.pop(dialogCtx),
                child: Text(tr('Cancel')),
              ),
              FilledButton(
                onPressed: isBusy
                    ? null
                    : () async {
                        if (!otpRequested) {
                          final digits = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
                          if (digits.length != 10) {
                            setDialogState(() => errorMsg = 'Please enter a valid 10-digit mobile number.');
                            return;
                          }
                          if (useRealBackend) {
                            setDialogState(() {
                              isBusy = true;
                              errorMsg = null;
                            });
                            try {
                              final res = await ref.read(apiClientProvider).dio.post(
                                    '/api/v1/doctor/lookup/request-otp',
                                    data: {'phone_number': digits},
                                  );
                              final data = res.data as Map<String, dynamic>;
                              setDialogState(() {
                                backendShareId = data['share_id']?.toString();
                                generatedOtp = data['dev_otp']?.toString();
                                otpRequested = true;
                                isBusy = false;
                              });
                            } catch (e) {
                              setDialogState(() {
                                isBusy = false;
                                errorMsg = 'Could not request OTP for that number. Please confirm patient is registered.';
                              });
                            }
                            return;
                          }
                          final code = (100000 + Random().nextInt(900000)).toString();
                          setDialogState(() {
                            generatedOtp = code;
                            otpRequested = true;
                            errorMsg = null;
                          });
                        } else {
                          final entered = otpCtrl.text.trim();
                          if (useRealBackend && backendShareId != null) {
                            setDialogState(() {
                              isBusy = true;
                              errorMsg = null;
                            });
                            try {
                              await ref.read(apiClientProvider).dio.post(
                                    '/api/v1/doctor/lookup/verify-otp',
                                    data: {'share_id': backendShareId, 'otp': entered},
                                  );
                            } catch (_) {
                              setDialogState(() {
                                isBusy = false;
                                errorMsg = 'Invalid or expired OTP. Please try again.';
                              });
                              return;
                            }
                          } else if (entered != generatedOtp) {
                            setDialogState(() => errorMsg = 'Invalid OTP. Please enter the 6-digit code shown above.');
                            return;
                          }
                          _recordPilotSummaryReview();
                          if (!dialogCtx.mounted) return;
                          Navigator.pop(dialogCtx);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(tr('Patient verified via Phone + OTP. Opening clinical summary.')),
                              backgroundColor: AppColors.emeraldSuccess,
                            ),
                          );
                          this.context.push(AppRoutes.clinicalReport);
                        }
                      },
                style: FilledButton.styleFrom(backgroundColor: AppColors.medicalBlue),
                child: Text(isBusy ? 'Please wait...' : (!otpRequested ? 'Send OTP' : 'Verify & Open Record')),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctorState = ref.watch(doctorProvider);
    final l10n = AppLocalizations(ref.watch(profileProvider).languagePreferences.appLanguage);
    final profile = doctorState.profile;
    final doctorName = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : 'Doctor';
    final specialty = profile?.specialization.isNotEmpty == true
        ? profile!.specialization
        : 'General Medicine OPD';

    final verificationStatus = profile?.verificationStatus ??
        doctorState.verificationStatus?.verificationStatus ??
        DoctorVerificationStatuses.verified;
    final isVerified = verificationStatus == DoctorVerificationStatuses.verified;
    final isSuspended = verificationStatus == DoctorVerificationStatuses.suspended;
    final isRejected = verificationStatus == DoctorVerificationStatuses.rejected;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(doctorName, style: AppStyles.heading3.copyWith(fontSize: 16)),
            Text(specialty, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Doctor Profile & Settings'),
            icon: const Icon(Icons.account_circle_outlined, color: AppColors.medicalBlue),
            onPressed: () => context.push(AppRoutes.doctorProfile),
          ),
          ArogyavaniBadge.doctorPortal(),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: tr('Sign Out'),
            onPressed: () {
              LogoutConfirmationDialog.show(
                context,
                message: 'Are you sure you want to sign out of the Doctor Consultation Hub?',
                onConfirmLogout: () {
                  ref.read(authProvider.notifier).signOut();
                  context.go(AppRoutes.roleSelection);
                },
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ref.watch(authProvider).isShowcaseMode) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt_rounded, size: 18, color: Color(0xFFD97706)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Developer Mode: Showcase Active (Doctor Portal)',
                        style: AppStyles.bodySmall.copyWith(
                          color: const Color(0xFF92400E),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Verification Notice if not verified
            if (!isVerified) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSuspended || isRejected
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSuspended || isRejected
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFFDE68A),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSuspended || isRejected
                          ? Icons.block_rounded
                          : Icons.hourglass_top_rounded,
                      color: isSuspended || isRejected
                          ? AppColors.coralError
                          : AppColors.warningText,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isSuspended
                                ? 'Account Suspended'
                                : (isRejected
                                    ? 'Registration Rejected'
                                    : 'Verification Pending Review'),
                            style: AppStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSuspended || isRejected
                                  ? AppColors.coralError
                                  : AppColors.warningText,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSuspended
                                ? 'Clinical record access and QR redemption are suspended.'
                                : (isRejected
                                    ? 'Your council registration was rejected. Please review profile.'
                                    : 'Patient QR pass redemption is restricted until council verification is approved.'),
                            style: AppStyles.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: isSuspended || isRejected
                                  ? const Color(0xFF991B1B)
                                  : const Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Action Tile: Scan QR Code
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text('$_pilotSummariesReviewed', style: AppStyles.heading3.copyWith(color: AppColors.medicalBlue)),
                        Text(l10n.summariesReviewed, style: AppStyles.bodySmall.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 32, color: AppColors.borderSubtle),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${(_pilotSummariesReviewed * 4.5).round()}m', style: AppStyles.heading3.copyWith(color: AppColors.emeraldSuccess)),
                        Text(l10n.estTimeSaved, style: AppStyles.bodySmall.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 32, color: AppColors.borderSubtle),
                  Expanded(
                    child: Column(
                      children: [
                        Text(tr('< 5s'), style: AppStyles.heading3.copyWith(color: const Color(0xFF7C3AED))),
                        Text(tr('AI Summary SLA'), style: AppStyles.bodySmall.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            ArogyavaniCard(
              padding: const EdgeInsets.all(18),
              onTap: () => context.push(AppRoutes.doctorQrScanner),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.emeraldSuccess),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.scanPatientQrTitle, style: AppStyles.heading3.copyWith(fontSize: 15)),
                        Text(tr('Instantly access patient clinical history'), style: AppStyles.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Action Tile: Lookup Patient by Phone + OTP
            ArogyavaniCard(
              padding: const EdgeInsets.all(18),
              onTap: () => _showPhoneOtpLookupDialog(context),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.phonelink_lock_rounded, color: Color(0xFF7C3AED)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.lookupPatientPhoneTitle, style: AppStyles.heading3.copyWith(fontSize: 15)),
                        Text(tr('Verify patient consent using mobile number & OTP'), style: AppStyles.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Action Tile: Shared Patient Records (Active Grants)
            ArogyavaniCard(
              padding: const EdgeInsets.all(18),
              onTap: () => context.push(AppRoutes.doctorSharedRecords),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.folder_shared_outlined, color: AppColors.medicalBlue),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(tr('Shared Patient Records'), style: AppStyles.heading3.copyWith(fontSize: 15)),
                            const SizedBox(width: 8),
                            if (doctorState.sharedRecords.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${doctorState.sharedRecords.length} Active',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.emeraldSuccess,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(tr('View active 24h patient clinical grants'), style: AppStyles.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Live OPD Queue Section
            Text(tr('Live OPD Queue (Ready for Consultation)'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final report = ref.watch(clinicalReportProvider).currentReport;
              final records = ref.watch(medicalRecordsProvider);
              final patientProfile = ref.watch(profileProvider).effectivePatientProfile;
              final hasVoiceIntake = !(report.tokenNumber == 'Live Voice Intake' &&
                  report.patientSpokenName == 'Live Patient');
              final rxCount = records.prescriptions.length;
              final labCount = records.labReports.length;
              final hasRecords = rxCount > 0 || labCount > 0 || records.uploadedDocuments.isNotEmpty;

              if (!hasVoiceIntake && !hasRecords) {
                return ArogyavaniCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFF1F5F9),
                        child: Icon(Icons.people_outline_rounded, color: AppColors.textMuted),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('No patients in queue yet'), style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                            Text(tr('Patients appear here after submitting a voice/text clinical intake or uploading records.'), style: AppStyles.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              final queueName = hasVoiceIntake && report.patientSpokenName.isNotEmpty
                  ? report.patientSpokenName
                  : (patientProfile.fullName.isNotEmpty ? patientProfile.fullName : 'Patient');
              final queueInitial = queueName[0].toUpperCase();
              final summaryBits = <String>[];
              if (hasVoiceIntake && report.chiefComplaints.isNotEmpty) {
                summaryBits.add('Symptoms: ${report.chiefComplaints.join(", ")}');
              }
              if (rxCount > 0) summaryBits.add('$rxCount Rx');
              if (labCount > 0) summaryBits.add('$labCount Lab${labCount > 1 ? "s" : ""}');
              final subtitleLine = summaryBits.isNotEmpty
                  ? summaryBits.join(' · ')
                  : 'Records ready for review';
              final badgeLabel = hasVoiceIntake ? report.tokenNumber : 'Records Uploaded';

              return ArogyavaniCard(
                onTap: () {
                  _recordPilotSummaryReview();
                  context.push(AppRoutes.clinicalReport);
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.medicalBlueSoft,
                      child: Text(queueInitial, style: const TextStyle(color: AppColors.medicalBlue, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$queueName ($badgeLabel)', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                          Text(subtitleLine, style: AppStyles.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
