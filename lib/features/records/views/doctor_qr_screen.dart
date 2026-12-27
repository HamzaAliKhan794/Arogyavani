import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/dev_mode_banner.dart';
import '../models/medical_record_model.dart';
import '../models/patient_share_model.dart';
import '../providers/medical_records_provider.dart';
import '../providers/patient_share_provider.dart';
import '../widgets/qr_code_display.dart';

import '../../../core/constants/app_localizations.dart';
class DoctorQrScreen extends ConsumerWidget {
  const DoctorQrScreen({super.key});

  Future<void> _handleRevoke(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Revoke Doctor Access?')),
        content: const Text(
          'Are you sure you want to revoke doctor access? '
          'This action will immediately terminate active consultation sessions and invalidate the QR code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.coralError),
            child: Text(tr('Revoke Access')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final shareState = ref.read(patientShareProvider);
    if (shareState.activeCreatedShare != null) {
      await ref.read(patientShareProvider.notifier).revokeShare(shareState.activeCreatedShare!.id);
    }
    ref.read(medicalRecordsProvider.notifier).revokeSession();

    messenger.showSnackBar(
      SnackBar(
        content: Text(tr('Doctor access pass terminated immediately.')),
        backgroundColor: AppColors.coralError,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(medicalRecordsProvider);
    final session = state.activeShareSession;
    final notifier = ref.read(medicalRecordsProvider.notifier);
    final shareState = ref.watch(patientShareProvider);
    final activeShare = shareState.activeCreatedShare;
    final isRevoked = (activeShare?.status == ShareStatuses.revoked) ||
        session.status == ShareSessionStatus.revoked;
    final isExpired = (activeShare?.isExpired ?? false) || session.isExpired;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.patientDashboard);
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Doctor Access Pass'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'Show QR at OPD Consultation Desk',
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
            tooltip: tr('Configure Permissions'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.push(AppRoutes.shareConfiguration),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DevModeBanner(
                message: 'Development Simulation: QR payload and access PIN (${session.accessPin}) are locally simulated for frontend evaluation. Production deployment requires ABDM HIU/HIP gateway digital signatures.',
              ),
              const SizedBox(height: 14),

              // Production QR Display Widget
              QrCodeDisplay(
                session: session,
                realQrToken: shareState.activeQrToken,
                onConfigureTap: () => context.push(AppRoutes.shareConfiguration),
                onRevokeTap: () => _handleRevoke(context, ref),
              ),
              const SizedBox(height: 20),

              // Action Options Grid
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.shareConfiguration),
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(tr('Customize Data'), style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.medicalBlue,
                        side: const BorderSide(color: AppColors.borderSubtle, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.shareAccessStatus),
                      icon: const Icon(Icons.history_rounded, size: 16),
                      label: Text(tr('Access Logs'), style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.borderSubtle, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Revoke or Re-generate Primary Action
              if (isRevoked || isExpired)
                FilledButton.icon(
                  onPressed: () {
                    notifier.resetShareSession();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(tr('New 15-minute secure QR pass generated')),
                        backgroundColor: AppColors.primaryTeal,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(tr('Generate New QR Pass')),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.medicalBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: shareState.isRevoking ? null : () => _handleRevoke(context, ref),
                  icon: shareState.isRevoking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.coralError),
                        )
                      : const Icon(Icons.block_rounded, size: 16, color: AppColors.coralError),
                  label: Text(
                    shareState.isRevoking ? 'Revoking Access...' : 'Revoke Doctor Access Now',
                    style: const TextStyle(color: AppColors.coralError, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFFECACA), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              const SizedBox(height: 20),

              // Trust & Security Notice Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock_clock_outlined, size: 18, color: AppColors.primaryTeal),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Time-Limited Ephemeral Authorization',
                            style: AppStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'This pass grants single-session read access to your authorized clinical health records. No data is stored outside the consultation session.',
                            style: AppStyles.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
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
