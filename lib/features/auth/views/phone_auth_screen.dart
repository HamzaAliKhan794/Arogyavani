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
import '../../../core/widgets/step_dots_indicator.dart';
import '../../profile/providers/profile_provider.dart';
import '../data/fake_auth_remote_data_source.dart';
import '../models/user_role.dart';
import '../providers/auth_provider.dart';

import '../../../core/constants/app_localizations.dart';
class PhoneAuthScreen extends ConsumerStatefulWidget {
  final bool isSignUp;

  const PhoneAuthScreen({
    super.key,
    this.isSignUp = false,
  });

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late bool _isSignUp;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.isSignUp;
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authProvider.notifier).clearError();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleGetCode() async {
    final currentLoading = ref.read(authProvider).isLoading;
    if (currentLoading) return; // Prevent duplicate in-flight requests

    if (_isSignUp) {
      final fullName = _nameController.text.trim();
      if (fullName.length < 2) {
        setState(() => _nameError = 'Please enter your full name to create an account.');
        return;
      }
      setState(() => _nameError = null);
      ref.read(profileProvider.notifier).updatePatientProfile(fullName: fullName);
    }

    final phone = _phoneController.text.trim();
    final success = await ref.read(authProvider.notifier).sendOtp(phone);
    if (success && mounted) {
      context.push(AppRoutes.otpVerification);
    }
  }

  Future<void> _handleDeveloperModeLogin() async {
    final currentLoading = ref.read(authProvider).isLoading;
    if (currentLoading) return; // Prevent duplicate concurrent login

    final success = await ref.read(authProvider.notifier).enterDeveloperModeShowcase(
          role: UserRole.patient,
        );
    if (success && mounted) {
      context.go(AppRoutes.patientDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isMockActive = ref.watch(authRemoteDataSourceProvider) is FakeAuthRemoteDataSource ||
        ApiConfig.isMockAuthEnabled;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              // Header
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
                    label: const Text(
                      'Back',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  ArogyavaniBadge.patient(),
                ],
              ),
              const SizedBox(height: 16),
              // Step Dots
              const StepDotsIndicator(totalSteps: 3, currentStep: 0),
              const SizedBox(height: 24),
              // Centered Main Card
              Expanded(
                child: SingleChildScrollView(
                  child: ArogyavaniCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _isSignUp ? 'Create Patient Account' : AppStrings.signInWithMobile,
                          style: AppStyles.heading2.copyWith(fontSize: 22),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isSignUp
                              ? 'Enter your mobile number to register your health ID'
                              : AppStrings.enterMobileNumber,
                          style: AppStyles.subtitle.copyWith(fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                        if (isMockActive) ...[
                          const SizedBox(height: 20),
                          // Development Notice Banner (strictly displayed when mock auth is active)
                          DevModeBanner(
                            message: AppStrings.devModeWarning,
                          ),
                        ] else if (ApiConfig.envShowcaseTestOtp.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.medicalBlueSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 16, color: AppColors.medicalBlue),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Showcase Mode: Supabase Auth with Predefined Test Credentials',
                                    style: AppStyles.bodySmall.copyWith(
                                      color: AppColors.medicalBlueDark,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        if (_isSignUp) ...[
                          TextField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: tr('Full Name'),
                              hintText: tr('Enter your full name'),
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                              errorText: _nameError,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Phone input
                        PhoneTextField(
                          controller: _phoneController,
                          errorText: authState.errorMessage,
                          onSubmitted: _handleGetCode,
                        ),
                        const SizedBox(height: 22),
                        // Primary CTA
                        PrimaryButton(
                          text: AppStrings.getVerificationCode,
                          isLoading: authState.isLoading,
                          onPressed: _handleGetCode,
                        ),
                        const SizedBox(height: 18),
                        // Mode switcher
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isSignUp ? 'Already registered?' : AppStrings.newToArogyavani,
                              style: AppStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isSignUp = !_isSignUp;
                                });
                              },
                              child: Text(
                                _isSignUp ? 'Sign In' : AppStrings.createAnAccount,
                                style: AppStyles.bodySmall.copyWith(
                                  color: AppColors.medicalBlue,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.borderSubtle)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'RESTRICTED SHOWCASE',
                                style: AppStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  letterSpacing: 0.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: AppColors.borderSubtle)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          key: const Key('developer_mode_showcase_button'),
                          onPressed: authState.isLoading ? null : _handleDeveloperModeLogin,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.medicalBlueDark,
                            backgroundColor: AppColors.medicalBlueSoft.withValues(alpha: 0.4),
                            side: const BorderSide(color: AppColors.medicalBlue, width: 1.2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          ),
                          icon: const Icon(Icons.bolt_rounded, size: 18, color: Color(0xFFF59E0B)),
                          label: const Text(
                            'Developer Mode – Enter Showcase',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SecurityLockFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
