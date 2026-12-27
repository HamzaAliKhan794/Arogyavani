import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/global_state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../../doctor/models/doctor_models.dart';
import '../../doctor/providers/doctor_provider.dart';
import '../providers/profile_provider.dart';

import '../../../core/constants/app_localizations.dart';
class DoctorProfileScreen extends ConsumerStatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  ConsumerState<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends ConsumerState<DoctorProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(doctorProvider.notifier).loadProfile();
      ref.read(doctorProvider.notifier).loadVerificationStatus();
    });
  }

  void _showEditProfileDialog(BuildContext context, DoctorProfileResponse? profile, String fallbackName) {
    final nameCtrl = TextEditingController(text: profile?.fullName ?? fallbackName);
    final specCtrl = TextEditingController(text: profile?.specialization ?? 'General Medicine');
    final qualCtrl = TextEditingController(text: profile?.qualificationDegrees ?? '');
    final expCtrl = TextEditingController(text: (profile?.yearsOfExperience ?? 0).toString());
    final affilCtrl = TextEditingController(text: profile?.clinicHospitalAffiliation ?? '');

    final localDoctor = ref.read(profileProvider).doctorProfile;
    final regNumber = (profile?.medicalRegistrationNumber.isNotEmpty == true)
        ? profile!.medicalRegistrationNumber
        : (localDoctor.registrationNumber.isNotEmpty
            ? localDoctor.registrationNumber
            : 'Not provided');
    final council = (profile?.medicalCouncilName.isNotEmpty == true)
        ? profile!.medicalCouncilName
        : 'Pending Council Verification';
    final isSuspended = profile?.isSuspended ?? false;
    final isInactive = !(profile?.isActive ?? true);

    if (isSuspended || isInactive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Profile edits are locked because this doctor account is suspended or inactive.')),
          backgroundColor: AppColors.coralError,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isSaving = ref.watch(doctorProvider).isUpdatingProfile;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.edit_note_rounded, color: AppColors.medicalBlue),
                const SizedBox(width: 8),
                Text(tr('Edit Professional Details'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update your clinical and institutional details. Council registration details are protected.',
                    style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),

                  // Full Name
                  Text(tr('Full Name (as per registration):'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      hintText: tr('Enter full name as per registration'),
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Specialization
                  Text(tr('Specialization / Department:'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: specCtrl,
                    decoration: InputDecoration(
                      hintText: tr('e.g. General Medicine & Diabetology'),
                      prefixIcon: Icon(Icons.medical_services_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Qualification Degrees
                  Text(tr('Qualifications & Degrees:'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: qualCtrl,
                    decoration: InputDecoration(
                      hintText: tr('e.g. MBBS, MD (Medicine)'),
                      prefixIcon: Icon(Icons.school_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Years of Experience
                  Text(tr('Years of Experience:'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: expCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: tr('e.g. 14'),
                      prefixIcon: Icon(Icons.history_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Clinic / Hospital Affiliation
                  Text(tr('Clinic / Hospital Affiliation:'), style: AppStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: affilCtrl,
                    decoration: InputDecoration(
                      hintText: tr('Enter clinic or hospital name'),
                      prefixIcon: Icon(Icons.local_hospital_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Protected Read-Only Notice
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.lock_rounded, size: 15, color: AppColors.textSecondary),
                            SizedBox(width: 6),
                            Text(
                              'Council-Verified (Read-Only)',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reg: $regNumber · Council: $council\nThese attributes require verified council documentation and cannot be modified directly.',
                          style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textSecondary, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: Text(tr('Cancel')),
              ),
              FilledButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final years = int.tryParse(expCtrl.text.trim()) ?? 0;
                        final update = DoctorProfileUpdate(
                          fullName: nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : null,
                          specialization: specCtrl.text.trim().isNotEmpty ? specCtrl.text.trim() : null,
                          qualificationDegrees: qualCtrl.text.trim().isNotEmpty ? qualCtrl.text.trim() : null,
                          yearsOfExperience: years > 0 ? years : null,
                          clinicHospitalAffiliation: affilCtrl.text.trim().isNotEmpty ? affilCtrl.text.trim() : null,
                        );

                        final success = await ref.read(doctorProvider.notifier).updateProfile(update);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(tr('Doctor profile updated successfully.')),
                                backgroundColor: AppColors.emeraldSuccess,
                              ),
                            );
                          } else {
                            final err = ref.read(doctorProvider).updateProfileError ?? 'Failed to update profile';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err), backgroundColor: AppColors.coralError),
                            );
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.medicalBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(tr('Save Changes')),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final d = state.doctorProfile;

    final doctorState = ref.watch(doctorProvider);
    final profile = doctorState.profile;
    final verification = doctorState.verificationStatus;

    final doctorName = profile?.fullName.isNotEmpty == true ? profile!.fullName : d.fullName;
    final specialty = profile?.specialization.isNotEmpty == true ? profile!.specialization : d.specialty;
    final regNumber = profile?.medicalRegistrationNumber.isNotEmpty == true
        ? profile!.medicalRegistrationNumber
        : d.registrationNumber;
    final profileHospital = profile?.clinicHospitalAffiliation;
    final hospital = (profileHospital != null && profileHospital.isNotEmpty)
        ? profileHospital
        : d.hospitalName;
    final profileQualifications = profile?.qualificationDegrees;
    final qualifications = (profileQualifications != null && profileQualifications.isNotEmpty)
        ? profileQualifications
        : d.qualifications;
    final yearsExp = profile?.yearsOfExperience ?? d.yearsOfExperience;
    final council = profile?.medicalCouncilName ?? verification?.medicalCouncilName ?? 'Delhi Medical Council';

    final verificationStatus = profile?.verificationStatus ??
        verification?.verificationStatus ??
        DoctorVerificationStatuses.verified;
    final isVerified = verificationStatus == DoctorVerificationStatuses.verified;
    final isPending = verificationStatus == DoctorVerificationStatuses.pending;
    final isSuspended = verificationStatus == DoctorVerificationStatuses.suspended;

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
            Text(tr('Doctor Clinical Profile'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'Reg: $regNumber · ${isVerified ? 'Verified' : (isPending ? 'Pending Review' : (isSuspended ? 'Suspended' : 'Rejected'))}',
              style: AppStyles.bodySmall.copyWith(
                color: isVerified ? AppColors.medicalBlue : (isPending ? AppColors.warningText : AppColors.coralError),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Edit Professional Details'),
            icon: const Icon(Icons.edit_outlined, color: AppColors.medicalBlue),
            onPressed: () => _showEditProfileDialog(context, profile, d.fullName),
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
              // Hero Doctor Card
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                  boxShadow: AppStyles.cardShadow,
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFDBEAFE), width: 1.5),
                          ),
                          child: const Center(
                            child: Icon(Icons.medical_information_outlined, color: AppColors.medicalBlue, size: 32),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      doctorName,
                                      style: AppStyles.heading2.copyWith(fontSize: 17),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: isVerified
                                          ? AppColors.emeraldBg
                                          : (isPending
                                              ? const Color(0xFFFEF3C7)
                                              : const Color(0xFFFEE2E2)),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      isVerified
                                          ? 'Verified MD'
                                          : (isPending
                                              ? 'Pending'
                                              : (isSuspended ? 'Suspended' : 'Rejected')),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: isVerified
                                            ? AppColors.emeraldSuccess
                                            : (isPending
                                                ? AppColors.warningText
                                                : AppColors.coralError),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                specialty,
                                style: AppStyles.bodySmall.copyWith(color: AppColors.medicalBlue, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                hospital,
                                style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: 14),

                    // Metrics Row
                    Row(
                      children: [
                        _DoctorStat(label: tr('Experience'), value: '$yearsExp Yrs'),
                        _DoctorStat(label: tr('OPD Room'), value: d.consultationRoom.split(',').first),
                        _DoctorStat(label: tr('MCI Reg'), value: isVerified ? 'Active' : 'Pending'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Medical Council Verification Status Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isVerified
                        ? const Color(0xFFA7F3D0)
                        : (isPending ? const Color(0xFFFDE68A) : const Color(0xFFFECACA)),
                    width: 1.2,
                  ),
                  boxShadow: AppStyles.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isVerified
                                  ? Icons.verified_user_rounded
                                  : (isPending ? Icons.hourglass_empty_rounded : Icons.cancel_outlined),
                              size: 20,
                              color: isVerified
                                  ? AppColors.emeraldSuccess
                                  : (isPending ? AppColors.warningText : AppColors.coralError),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Medical Council Verification',
                              style: AppStyles.heading3.copyWith(fontSize: 14.5),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isVerified
                                ? AppColors.emeraldBg
                                : (isPending ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            verificationStatus.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: isVerified
                                  ? AppColors.emeraldSuccess
                                  : (isPending ? AppColors.warningText : AppColors.coralError),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(tr('Council: '), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                        Expanded(
                          child: Text(
                            council,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(tr('Registry Status: '), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                        Text(
                          isVerified ? 'Council Verified & Active' : 'Verification Under Review',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isVerified ? AppColors.emeraldSuccess : AppColors.warningText,
                          ),
                        ),
                      ],
                    ),
                    if (verification?.verificationNotes != null && verification!.verificationNotes!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Text(
                          'Verification Note: ${verification.verificationNotes}',
                          style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                    if (!isVerified) ...[
                      const SizedBox(height: 10),
                      Text(
                        isPending
                          ? 'Your medical council registration is under active verification. Patient QR pass redemption is restricted until verified.'
                          : (isSuspended
                              ? 'This doctor account is currently suspended. Clinical records cannot be accessed or redeemed.'
                              : 'Your medical council verification was rejected. Please review your credentials or contact support.'),
                        style: AppStyles.bodySmall.copyWith(
                          fontSize: 11.5,
                          color: isPending ? AppColors.warningText : AppColors.coralError,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Qualifications & Timings Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                  boxShadow: AppStyles.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Credentials & Hospital Schedule'), style: AppStyles.heading3.copyWith(fontSize: 14.5)),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.school_outlined, size: 18, color: AppColors.medicalBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            qualifications,
                            style: AppStyles.bodySmall.copyWith(color: AppColors.textPrimary, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.schedule_rounded, size: 18, color: AppColors.medicalBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'OPD Duty: ${d.opdTiming}',
                            style: AppStyles.bodySmall.copyWith(color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          d.registrationNumber.isNotEmpty ? Icons.pending_actions_rounded : Icons.info_outline_rounded,
                          size: 18,
                          color: d.registrationNumber.isNotEmpty ? AppColors.medicalBlue : AppColors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            d.registrationNumber.isNotEmpty
                                ? 'Digital Prescription Certificate: Pending council verification'
                                : 'Digital Prescription Certificate: Not configured',
                            style: AppStyles.bodySmall.copyWith(
                              color: d.registrationNumber.isNotEmpty ? AppColors.medicalBlue : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Doctor Settings Actions
              Text(tr('Consultation Terminal Settings'), style: AppStyles.heading3.copyWith(fontSize: 15)),
              const SizedBox(height: 10),

              _DoctorMenuTile(
                icon: Icons.folder_shared_outlined,
                title: tr('Shared Patient Records'),
                subtitle: tr('View active 24-hour patient clinical record grants'),
                onTap: () => context.push(AppRoutes.doctorSharedRecords),
              ),
              const SizedBox(height: 8),

              _DoctorMenuTile(
                icon: Icons.tune_rounded,
                title: tr('Consultation Preferences'),
                subtitle: tr('Slot pacing (15 min), auto-queue advance & SOAP view'),
                onTap: () => context.push(AppRoutes.doctorConsultationPreferences),
              ),
              const SizedBox(height: 8),

              _DoctorMenuTile(
                icon: Icons.notifications_none_rounded,
                title: tr('Clinical Notification Settings'),
                subtitle: tr('New token in queue, emergency arrivals & critical lab alerts'),
                onTap: () => context.push(AppRoutes.doctorNotifications),
              ),
              const SizedBox(height: 8),

              _DoctorMenuTile(
                icon: Icons.admin_panel_settings_outlined,
                title: tr('Doctor Account & Hospital Affiliation'),
                subtitle: tr('Registration certificate, clinic branding & letterhead'),
                onTap: () => context.push(AppRoutes.doctorSettings),
              ),
              const SizedBox(height: 8),

              _DoctorMenuTile(
                icon: Icons.help_outline_rounded,
                title: tr('Doctor Clinical Guide & Support'),
                subtitle: tr('Optical scanner troubleshooting & physician helpline'),
                onTap: () => context.push(AppRoutes.doctorHelp),
              ),
              const SizedBox(height: 16),

              // Sign Out Doctor
              InkWell(
                onTap: () {
                  LogoutConfirmationDialog.show(
                    context,
                    onConfirmLogout: () {
                      ref.read(authProvider.notifier).signOut();
                      context.go(AppRoutes.roleSelection);
                    },
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2).withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.logout_rounded, color: AppColors.coralError, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sign Out of Doctor Portal',
                          style: AppStyles.bodyMedium.copyWith(color: AppColors.coralError, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.coralError),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorStat extends StatelessWidget {
  final String label;
  final String value;

  const _DoctorStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.medicalBlue),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _DoctorMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DoctorMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderSubtle, width: 1.2),
          boxShadow: AppStyles.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.medicalBlue, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
