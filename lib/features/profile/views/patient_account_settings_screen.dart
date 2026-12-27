import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_styles.dart';
import '../providers/profile_provider.dart';

import '../../../core/constants/app_localizations.dart';
class PatientAccountSettingsScreen extends ConsumerStatefulWidget {
  const PatientAccountSettingsScreen({super.key});

  @override
  ConsumerState<PatientAccountSettingsScreen> createState() => _PatientAccountSettingsScreenState();
}

class _PatientAccountSettingsScreenState extends ConsumerState<PatientAccountSettingsScreen> {
  int _cacheSizeMb = 12;

  void _showChangePhoneDialog() {
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(tr('Update Mobile Number')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'A verification OTP will be sent to your new mobile number before updating your health account.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                prefixText: '+91 ',
                labelText: tr('New Mobile Number'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () {
              final raw = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
              if (raw.length != 10) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr('Please enter a valid 10-digit mobile number.')),
                    backgroundColor: AppColors.coralError,
                  ),
                );
                return;
              }
              final formatted = '+91 $raw';
              ref.read(profileProvider.notifier).updatePatientProfile(
                    mobileNumber: formatted,
                  );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Mobile number updated to $formatted.'),
                  backgroundColor: AppColors.primaryTeal,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: Text(tr('Update Number')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final p = profileState.effectivePatientProfile;
    final pmJayLinked = profileState.pmJayLinked;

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
            Text(tr('Account Settings'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              'Security, ABHA & System Preferences',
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
            // Registered Phone Section
            Text(tr('Authentication & Mobile'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                boxShadow: AppStyles.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                    child: const Icon(Icons.phone_android_rounded, color: AppColors.medicalBlue, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(p.mobileNumber, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(tr('Verified'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.emeraldSuccess)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(tr('Primary login & consultation token dispatch'), style: AppStyles.bodySmall.copyWith(fontSize: 11.5)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _showChangePhoneDialog,
                    child: Text(tr('Change'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Government Health Identifiers
            Text(tr('National Digital Health (ABDM)'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                boxShadow: AppStyles.cardShadow,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                        child: const Icon(Icons.credit_card_rounded, color: AppColors.medicalBlue, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ABHA ID: ${p.abhaId}', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                            Text('ABHA Address: ${p.abhaAddress}', style: AppStyles.bodySmall.copyWith(color: AppColors.medicalBlue, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      const Icon(Icons.check_circle_rounded, color: AppColors.emeraldSuccess, size: 20),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.health_and_safety_outlined, size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Ayushman Bharat PM-JAY'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text(
                              pmJayLinked ? 'Linked to ABHA · Up to ₹5L coverage active' : 'Not linked yet',
                              style: AppStyles.bodySmall.copyWith(
                                fontSize: 11,
                                color: pmJayLinked ? AppColors.emeraldSuccess : AppColors.textSecondary,
                                fontWeight: pmJayLinked ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          final next = !pmJayLinked;
                          ref.read(profileProvider.notifier).setPmJayLinked(next);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(next
                                  ? 'Ayushman Bharat PM-JAY linked to your ABHA ID.'
                                  : 'PM-JAY link removed.'),
                              backgroundColor: next ? AppColors.emeraldSuccess : AppColors.textSecondary,
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: const Size(0, 32),
                        ),
                        child: Text(pmJayLinked ? 'Linked ✓' : 'Link', style: const TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Security & App Lock
            Text(tr('Security & Biometrics'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                boxShadow: AppStyles.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(tr('Biometric / Screen Lock'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(tr('Require fingerprint or Face Unlock to open MediAssist'), style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      value: profileState.biometricLock,
                      activeTrackColor: AppColors.medicalBlue,
                      onChanged: (val) => ref.read(profileProvider.notifier).setSecurityToggles(biometricLock: val),
                    ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    SwitchListTile(
                      title: Text(tr('Two-Factor Vault Protection'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text(tr('Require OTP before downloading full PDF medical archive'), style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      value: profileState.otpVaultAccess,
                      activeTrackColor: AppColors.medicalBlue,
                      onChanged: (val) => ref.read(profileProvider.notifier).setSecurityToggles(otpVaultAccess: val),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Danger Zone
            Text(tr('Storage & Data Management'), style: AppStyles.heading3.copyWith(fontSize: 15)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _cacheSizeMb == 0
                  ? null
                  : () {
                      final freed = _cacheSizeMb;
                      setState(() => _cacheSizeMb = 0);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Local cache cleared successfully. $freed MB freed.')),
                      );
                    },
              icon: const Icon(Icons.cleaning_services_rounded, size: 16),
              label: Text(
                _cacheSizeMb == 0
                    ? 'Temporary Cache Cleared (0 MB)'
                    : 'Clear Temporary Cache ($_cacheSizeMb MB)',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(tr('Deactivate Vault')),
                    content: Text(tr('This will delete all offline medical records stored on this device. Your government ABHA record remains unaffected.')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.coralError),
                        child: Text(tr('Confirm Deactivate')),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.coralError),
              label: Text(tr('Deactivate Local Medical Vault'), style: TextStyle(color: AppColors.coralError)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFECACA)),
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
