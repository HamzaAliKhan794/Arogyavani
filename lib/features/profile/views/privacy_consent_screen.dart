import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../records/providers/medical_records_provider.dart';
import '../providers/profile_provider.dart';

@JS('downloadTextFile')
external JSBoolean _downloadWebTextFile(JSString filename, JSString content, JSString mimeType);

class PrivacyConsentScreen extends ConsumerWidget {
  const PrivacyConsentScreen({super.key});

  void _downloadHealthArchive(BuildContext context, WidgetRef ref) {
    final profileState = ref.read(profileProvider);
    final recordsState = ref.read(medicalRecordsProvider);
    final p = profileState.patientProfile;
    final c = profileState.privacyConsent;

    final archive = {
      'exported_at': DateTime.now().toIso8601String(),
      'framework': 'DPDP Act 2023 (India)',
      'patient_profile': {
        'full_name': p?.fullName,
        'age': p?.age,
        'gender': p?.gender,
        'blood_group': p?.bloodGroup,
        'phone_number': p?.mobileNumber,
        'email': p?.email,
        'abha_id': p?.abhaId,
      },
      'language_preferences': {
        'app_language': profileState.languagePreferences.appLanguage,
        'voice_intake_language': profileState.languagePreferences.voiceIntakeLanguage,
      },
      'privacy_consents': {
        'abha_gateway_consent': c.abhaGatewayConsent,
        'ai_voice_processing_consent': c.aiVoiceProcessingConsent,
        'auto_revoke_doctor_qr': c.autoRevokeDoctorQr,
        'anonymized_research_consent': c.anonymizedResearchConsent,
      },
      'opd_visits_count': recordsState.opdVisits.length,
      'lab_reports': recordsState.labReports
          .map((l) => {
                'id': l.id,
                'test_name': l.testName,
                'lab_name': l.labName,
                'test_date': l.testDate.toIso8601String(),
                'summary': l.resultSummary,
                'parameters': l.parameters
                    .map((pr) => {
                          'name': pr.name,
                          'value': pr.value,
                          'unit': pr.unit,
                          'reference_range': pr.referenceRange,
                          'is_abnormal': pr.isAbnormal,
                        })
                    .toList(),
              })
          .toList(),
      'prescriptions': recordsState.prescriptions
          .map((rx) => {
                'id': rx.id,
                'doctor_name': rx.doctorName,
                'clinic_name': rx.clinicName,
                'diagnosis': rx.diagnosis,
                'prescribed_date': rx.prescribedDate.toIso8601String(),
                'medications': rx.medications
                    .map((m) => {
                          'name': m.name,
                          'dosage': m.dosage,
                          'frequency': m.frequency,
                          'duration': m.duration,
                        })
                    .toList(),
              })
          .toList(),
      'reminders': recordsState.reminders,
      'local_storage_snapshot': {
        'voice_history': LocalStorageBridge.load('voice_history'),
        'support_tickets': LocalStorageBridge.load('support_tickets'),
      },
    };

    final prettyJson = const JsonEncoder.withIndent('  ').convert(archive);
    bool downloaded = false;
    if (kIsWeb) {
      try {
        downloaded = _downloadWebTextFile(
          'mediassist_health_archive.json'.toJS,
          prettyJson.toJS,
          'application/json;charset=utf-8'.toJS,
        ).toDart;
      } catch (_) {}
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Health archive downloaded (mediassist_health_archive.json).'
              : 'Health archive generated (${prettyJson.length} bytes).',
        ),
        backgroundColor: AppColors.emeraldSuccess,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _confirmAndEraseAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: AppColors.coralError),
            SizedBox(width: 8),
            Expanded(child: Text('Delete Account & Data?')),
          ],
        ),
        content: const Text(
          'Under the DPDP Act 2023 (Right to Erasure), this will:\n'
          '• Revoke all active doctor access passes & consents\n'
          '• Request deactivation of your backend account (if connected)\n'
          '• Permanently clear all local health data stored in this browser\n\n'
          'This action cannot be undone.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coralError),
            child: const Text('Erase & Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Best-effort backend DPDP erasure request when real auth is active
    final authState = ref.read(authProvider);
    if (!ApiConfig.isMockAuthEnabled && authState.isAuthenticated) {
      try {
        await ref.read(apiClientProvider).dio.post('/api/v1/patient/privacy/erasure-request');
      } catch (_) {}
    }

    LocalStorageBridge.clearAll();
    ref.read(authProvider.notifier).signOut();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your local data has been erased and account erasure has been requested.'),
        backgroundColor: AppColors.coralError,
        duration: Duration(seconds: 3),
      ),
    );
    context.go(AppRoutes.roleSelection);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(profileProvider).privacyConsent;
    final notifier = ref.read(profileProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.patientProfile);
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Privacy & Consent', style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'DPDP Act 2023 & Clinical Data Sovereignty',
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
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          children: [
            // Trust & Security Notice Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.emeraldBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user_rounded, color: AppColors.emeraldSuccess, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Patient-First Data Sovereignty (DPDP Act 2023)',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.emeraldSuccess),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'You maintain complete control over your clinical records. No hospital, doctor or laboratory can view your records without your explicit, time-limited QR or OTP consent.',
                          style: AppStyles.bodySmall.copyWith(fontSize: 11.5, height: 1.4, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // DPDP Privacy Notice & Grievance Officer Card
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                boxShadow: AppStyles.cardShadow,
              ),
              child: ExpansionTile(
                shape: const Border(),
                leading: const Icon(Icons.policy_outlined, color: AppColors.medicalBlue),
                title: const Text(
                  'DPDP Act 2023 Privacy Notice',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  'Purpose, retention policy & Grievance Officer contact',
                  style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: const [
                  Text(
                    '• Purpose: Structuring spoken symptoms into clinical summaries, OCR parsing of uploaded prescriptions/lab reports, and consent-gated doctor sharing.\n'
                    '• Retention: Voice audio auto-expires after 30 days (7 days if failed). QR share passes expire in 15 minutes; doctor sessions expire in 24 hours.\n'
                    '• Security: ES256 JWT authentication, rate limiting on sensitive OTP endpoints, security headers, and redacted immutable audit logs.\n'
                    '• Grievance Officer: privacy@mediassist.health (SLA: 7 working days).',
                    style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Active Consents
            Text('Active Healthcare Consents', style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),

            _ConsentSwitchCard(
              title: 'ABDM Health Information Exchange (HIE)',
              subtitle: 'Allow verified diagnostic labs and hospitals to link records with your ABHA ID',
              icon: Icons.hub_outlined,
              value: consent.abhaGatewayConsent,
              onChanged: (val) => notifier.updatePrivacyConsent(abhaGatewayConsent: val),
            ),
            const SizedBox(height: 10),

            _ConsentSwitchCard(
              title: 'AI Clinical Voice Scribe Processing',
              subtitle: 'Allow speech-to-text to structure Chief Complaints & HPI summaries',
              icon: Icons.mic_none_rounded,
              value: consent.aiVoiceProcessingConsent,
              onChanged: (val) => notifier.updatePrivacyConsent(aiVoiceProcessingConsent: val),
            ),
            const SizedBox(height: 10),

            _ConsentSwitchCard(
              title: 'Automatic Doctor QR Pass Invalidation',
              subtitle: 'Automatically terminate doctor access passes as soon as consultation concludes',
              icon: Icons.timer_off_outlined,
              value: consent.autoRevokeDoctorQr,
              onChanged: (val) => notifier.updatePrivacyConsent(autoRevokeDoctorQr: val),
            ),
            const SizedBox(height: 10),

            _ConsentSwitchCard(
              title: 'Anonymized Clinical Research Contribution',
              subtitle: 'Help medical research by donating de-identified symptom telemetry (Opt-in only)',
              icon: Icons.science_outlined,
              value: consent.anonymizedResearchConsent,
              onChanged: (val) => notifier.updatePrivacyConsent(anonymizedResearchConsent: val),
            ),
            const SizedBox(height: 24),

            // Data Rights & Portability
            Text('Data Portability & Erasure Rights', style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: () => _downloadHealthArchive(context, ref),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Download My Health Archive (JSON)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.medicalBlue,
                side: const BorderSide(color: AppColors.medicalBlue),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: () {
                notifier.updatePrivacyConsent(
                  abhaGatewayConsent: false,
                  aiVoiceProcessingConsent: false,
                  anonymizedResearchConsent: false,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All third-party data sharing consents have been revoked.'),
                    backgroundColor: AppColors.coralError,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              icon: const Icon(Icons.block_rounded, size: 18, color: AppColors.coralError),
              label: const Text('Revoke All Active Consents', style: TextStyle(color: AppColors.coralError)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFECACA)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),

            FilledButton.icon(
              onPressed: () => _confirmAndEraseAccount(context, ref),
              icon: const Icon(Icons.delete_forever_rounded, size: 18),
              label: const Text('Delete My Account & Erase All Data'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coralError,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ConsentSwitchCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ConsentSwitchCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
        boxShadow: AppStyles.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: value ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: value ? AppColors.medicalBlue : AppColors.textMuted, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: AppColors.medicalBlue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
