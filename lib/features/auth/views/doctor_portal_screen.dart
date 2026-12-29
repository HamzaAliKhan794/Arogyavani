import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/arogyavani_badge.dart';
import '../../../core/widgets/arogyavani_card.dart';
import '../../../core/widgets/dev_mode_banner.dart';
import '../../../core/widgets/phone_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/security_lock_footer.dart';
import '../../doctor/models/doctor_models.dart';
import '../../doctor/providers/doctor_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/user_role.dart';
import '../providers/auth_provider.dart';

import '../../../core/constants/app_localizations.dart';
class DoctorPortalScreen extends ConsumerStatefulWidget {
  const DoctorPortalScreen({super.key});

  @override
  ConsumerState<DoctorPortalScreen> createState() => _DoctorPortalScreenState();
}

class _DoctorPortalScreenState extends ConsumerState<DoctorPortalScreen> {
  late final TextEditingController _licenseController;
  late final TextEditingController _phoneController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _licenseController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _licenseController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleDoctorOtpLogin() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Please enter a valid 10-digit mobile number.')),
          backgroundColor: AppColors.coralError,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    ref.read(authProvider.notifier).selectRole(UserRole.doctor);
    final success = await ref.read(authProvider.notifier).sendOtp(phone);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (success) {
      context.push(AppRoutes.otpVerification);
    } else {
      final err = ref.read(authProvider).errorMessage ?? 'Could not send OTP. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.coralError),
      );
    }
  }

  Future<void> _handleDoctorSignIn() async {
    final license = _licenseController.text.trim();
    final isValidFormat = RegExp(r'^[A-Za-z0-9\-/]{5,}$').hasMatch(license);
    if (!isValidFormat) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Please enter a valid Medical Registration / License ID (min 5 characters, e.g. MCI-12345-DEL).')),
          backgroundColor: AppColors.coralError,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    final success = await ref.read(authProvider.notifier).enterDeveloperModeShowcase(
          role: UserRole.doctor,
        );
    try {
      ref.read(profileProvider.notifier).updateDoctorProfile(
            registrationNumber: license,
          );
      await ref.read(doctorProvider.notifier).updateProfile(
            DoctorProfileUpdate(fullName: 'Doctor ($license)'),
          );
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
      if (!success) {
        ref.read(authProvider.notifier).selectRole(UserRole.doctor);
      }
      context.go(AppRoutes.doctorDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => context.pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    label: Text(
                      AppStrings.changeRole,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  ArogyavaniBadge.doctorPortal(),
                ],
              ),
              const SizedBox(height: 32),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Doctor Portal',
                      style: AppStyles.heading1.copyWith(fontSize: 28),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Consultation queue & structured patient review',
                      style: AppStyles.subtitle.copyWith(fontSize: 14.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ArogyavaniCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!ApiConfig.isMockAuthEnabled) ...[
                      PhoneTextField(controller: _phoneController),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        text: tr('Get Verification Code'),
                        icon: Icons.sms_outlined,
                        backgroundColor: AppColors.primaryTeal,
                        isLoading: _isLoading,
                        onPressed: _handleDoctorOtpLogin,
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Expanded(child: Divider(color: AppColors.borderSubtle)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'RESTRICTED SHOWCASE',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                            ),
                          ),
                          Expanded(child: Divider(color: AppColors.borderSubtle)),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      const DevModeBanner(
                        message: 'Enter your Medical License / Registration ID to open the Doctor Consultation Hub.',
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      'Doctor Registration / Medical License ID',
                      style: AppStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                      ),
                      alignment: Alignment.centerLeft,
                      child: TextField(
                        controller: _licenseController,
                        style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: tr('e.g. MCI-12345-DEL'),
                          prefixIcon: Icon(Icons.verified_user_outlined, size: 20, color: AppColors.primaryTeal),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      text: tr('Enter Doctor Consultation Hub'),
                      icon: Icons.login_rounded,
                      backgroundColor: ApiConfig.isMockAuthEnabled ? AppColors.primaryTeal : AppColors.textSecondary,
                      isLoading: _isLoading,
                      onPressed: _handleDoctorSignIn,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const SecurityLockFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
