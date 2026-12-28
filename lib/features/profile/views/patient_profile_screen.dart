import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/global_state_views.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/medical_history_model.dart';
import '../providers/profile_provider.dart';
import '../widgets/family_profile_switcher.dart';

class PatientProfileScreen extends ConsumerWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
    final l10n = AppLocalizations(state.languagePreferences.appLanguage);
    final authState = ref.watch(authProvider);

    // If real auth mode and profile not yet loaded, trigger fetch
    if (!state.isMock &&
        authState.isAuthenticated &&
        state.patientProfile == null &&
        !state.isLoadingProfile &&
        state.profileError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(profileProvider.notifier).loadPatientProfile();
        ref.read(profileProvider.notifier).loadMedicalHistory();
      });
    }

    if (!state.isMock && state.isLoadingProfile && state.patientProfile == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: Text(tr('My Health Profile'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Loading health profile from MediAssist...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (!state.isMock && state.profileError != null && state.patientProfile == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: Text(tr('My Health Profile'), style: AppStyles.heading3.copyWith(fontSize: 16.5)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ArogyavaniErrorView(
              message: state.profileError!,
              onRetry: () {
                ref.read(profileProvider.notifier).loadPatientProfile();
                ref.read(profileProvider.notifier).loadMedicalHistory();
              },
            ),
          ),
        ),
      );
    }

    final p = state.effectivePatientProfile;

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
            Text(l10n.myHealthProfile, style: AppStyles.heading3.copyWith(fontSize: 16.5)),
            Text(
              '${tr('Patient ID')}: ${p.id}',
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
            tooltip: tr('Edit Profile'),
            icon: const Icon(Icons.edit_outlined, color: AppColors.medicalBlue),
            onPressed: () => context.push(AppRoutes.patientEditProfile),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero Profile Summary Card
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
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppColors.medicalBlueSoft,
                          child: Text(
                            p.fullName.isNotEmpty ? p.fullName[0] : 'H',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.medicalBlue,
                            ),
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
                                      p.fullName,
                                      style: AppStyles.heading2.copyWith(fontSize: 17),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: AppColors.emeraldBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      tr('ABHA Ready'),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.emeraldSuccess,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  if (p.gender.trim().isNotEmpty) tr(p.gender.trim()),
                                  if (p.age > 0) '${p.age} ${tr('yrs')}',
                                ].join(', ') +
                                    (p.mobileNumber.trim().isNotEmpty ? ' · ${p.mobileNumber.trim()}' : ''),
                                style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              // ABHA ID Pill with Copy
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: p.abhaId));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(tr('ABHA ID copied to clipboard')),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'ABHA: ${p.abhaId.trim().toLowerCase() == 'not linked' ? tr('Not linked') : p.abhaId}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.copy_rounded, size: 12, color: AppColors.textMuted),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: 14),

                    // Vitals Quick Grid
                    Row(
                      children: [
                        _VitalMetricTile(
                          label: l10n.bloodGroup,
                          value: p.bloodGroup.trim().isNotEmpty ? p.bloodGroup : '—',
                        ),
                        _VitalMetricTile(
                          label: tr('Age'),
                          value: p.age > 0 ? '${p.age} ${tr('Yrs')}' : '—',
                        ),
                        _VitalMetricTile(
                          label: tr('Height'),
                          value: p.heightCm > 0 ? '${p.heightCm.toInt()} cm' : '—',
                        ),
                        _VitalMetricTile(
                          label: tr('Weight'),
                          value: p.weightKg > 0 ? '${p.weightKg.toInt()} kg' : '—',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Emergency Contact Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
                  boxShadow: AppStyles.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone_in_talk_rounded, color: AppColors.coralError, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.emergencyContact, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          Text(
                            (p.emergencyContactName.trim().isEmpty && p.emergencyContactPhone.trim().isEmpty)
                                ? tr('Not set — add via Edit Personal Info')
                                : [p.emergencyContactName.trim(), p.emergencyContactPhone.trim()]
                                    .where((s) => s.isNotEmpty)
                                    .join(' · '),
                            style: AppStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Active Medical History Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSubtle),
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
                            const Icon(Icons.medical_services_outlined, color: AppColors.medicalBlue, size: 20),
                            const SizedBox(width: 8),
                            Text(l10n.medicalHistory, style: AppStyles.heading3.copyWith(fontSize: 15)),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: () => _showMedicalHistoryDialog(context, ref, existing: state.medicalHistory),
                          icon: Icon(
                            state.medicalHistory != null ? Icons.edit_outlined : Icons.add_circle_outline_rounded,
                            size: 16,
                          ),
                          label: Text(
                            state.medicalHistory != null ? 'Edit' : l10n.addEntry,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (state.isLoadingMedicalHistory)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      )
                    else if (state.medicalHistory != null) ...[
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.medicalBlueSoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              MedicalHistoryCategories.getDisplayName(state.medicalHistory!.category),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.medicalBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (state.medicalHistory!.severity != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.amberBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                MedicalHistorySeverities.getDisplayName(state.medicalHistory!.severity),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.amberWarning,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.medicalHistory!.title,
                        style: AppStyles.heading2.copyWith(fontSize: 15.5),
                      ),
                      if (state.medicalHistory!.description != null && state.medicalHistory!.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          state.medicalHistory!.description!,
                          style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                      if (state.medicalHistory!.onsetDate != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Diagnosed: ${DateFormat('dd MMM yyyy').format(state.medicalHistory!.onsetDate!)}',
                          style: AppStyles.bodySmall.copyWith(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ] else ...[
                      Text(
                        l10n.noMedicalHistory,
                        style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Family Profiles (Proxy Accounts) Management Card
              const FamilyProfilesCard(),
              const SizedBox(height: 20),

              // Menu Settings Section
              Text(l10n.accountAndPreferences, style: AppStyles.heading3.copyWith(fontSize: 15)),
              const SizedBox(height: 10),

              _SettingsMenuTile(
                icon: Icons.person_outline_rounded,
                title: l10n.editPersonalInfo,
                subtitle: tr('Name, email, gender, emergency contact & address'),
                onTap: () => context.push(AppRoutes.patientEditProfile),
              ),
              const SizedBox(height: 8),

              _SettingsMenuTile(
                icon: Icons.admin_panel_settings_outlined,
                title: l10n.accountSettingsAbha,
                subtitle: tr('Manage phone, linked ABHA card & app security'),
                onTap: () => context.push(AppRoutes.patientSettings),
              ),
              const SizedBox(height: 8),

              _SettingsMenuTile(
                icon: Icons.notifications_none_rounded,
                title: l10n.notificationPrefs,
                subtitle: tr('OPD queue turns, pill reminders & lab alerts'),
                onTap: () => context.push(AppRoutes.notificationPreferences),
              ),
              const SizedBox(height: 8),

              _SettingsMenuTile(
                icon: Icons.language_rounded,
                title: l10n.languagePreferencesTitle,
                subtitle: tr('App display language & AI voice intake dialect'),
                onTap: () => context.push(AppRoutes.languagePreferences),
              ),
              const SizedBox(height: 8),

              _SettingsMenuTile(
                icon: Icons.security_rounded,
                title: l10n.privacyConsentTitle,
                subtitle: tr('ABDM data sharing permissions & audit trail'),
                onTap: () => context.push(AppRoutes.privacyConsent),
              ),
              const SizedBox(height: 8),

              _SettingsMenuTile(
                icon: Icons.help_outline_rounded,
                title: tr('Help & Clinical Helpline'),
                subtitle: tr('FAQs, patient guide & 24/7 National Health line (1075)'),
                onTap: () => context.push(AppRoutes.helpSupport),
              ),
              const SizedBox(height: 14),

              // Sign Out Tile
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
                          tr('Sign Out of MediAssist'),
                          style: AppStyles.bodyMedium.copyWith(
                            color: AppColors.coralError,
                            fontWeight: FontWeight.w700,
                          ),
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

class _VitalMetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _VitalMetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.medicalBlue,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppStyles.bodySmall.copyWith(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsMenuTile({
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

Future<void> _showMedicalHistoryDialog(
  BuildContext context,
  WidgetRef ref, {
  MedicalHistoryModel? existing,
}) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _MedicalHistoryEntryDialog(existing: existing, ref: ref),
  );
}

class _MedicalHistoryEntryDialog extends StatefulWidget {
  final MedicalHistoryModel? existing;
  final WidgetRef ref;

  const _MedicalHistoryEntryDialog({
    this.existing,
    required this.ref,
  });

  @override
  State<_MedicalHistoryEntryDialog> createState() => _MedicalHistoryEntryDialogState();
}

class _MedicalHistoryEntryDialogState extends State<_MedicalHistoryEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _category;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  String? _severity;
  DateTime? _onsetDate;
  late bool _isActive;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _category = item?.category ?? MedicalHistoryCategories.chronicCondition;
    _titleController = TextEditingController(text: item?.title ?? '');
    _descriptionController = TextEditingController(text: item?.description ?? '');
    _severity = item?.severity;
    _onsetDate = item?.onsetDate;
    _isActive = item?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final payload = MedicalHistoryCreateUpdate(
      category: _category,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      severity: _severity,
      onsetDate: _onsetDate,
      isActive: _isActive,
    );

    final success = await widget.ref.read(profileProvider.notifier).saveMedicalHistory(
          payload,
          historyId: widget.existing?.id,
        );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existing != null
                ? tr('Medical history record updated successfully.')
                : tr('Medical history record saved successfully.'),
          ),
          backgroundColor: AppColors.emeraldSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final error = widget.ref.read(profileProvider).medicalHistoryError ??
          'Failed to save medical history. Please verify your inputs and try again.';
      setState(() {
        _isSubmitting = false;
        _errorMessage = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.existing != null ? 'Edit Medical History' : 'Add Medical History',
        style: AppStyles.heading3.copyWith(fontSize: 18),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: AppColors.coralError, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(fontSize: 12, color: AppColors.coralError),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Category
                Text(tr('Category'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: MedicalHistoryCategories.all.map((cat) {
                    return DropdownMenuItem(
                      value: cat,
                      child: Text(MedicalHistoryCategories.getDisplayName(cat), style: const TextStyle(fontSize: 13.5)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 12),

                // Title
                Text(tr('Condition / Record Title *'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    hintText: tr('e.g. Hypertension, Penicillin Allergy'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a title or condition name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Description
                Text(tr('Clinical Notes / Details'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: tr('Optional notes, reaction triggers, or treatment'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),

                // Severity
                Text(tr('Severity (Optional)'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String?>(
                  initialValue: _severity,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(tr('Unspecified'), style: TextStyle(fontSize: 13.5, color: AppColors.textMuted)),
                    ),
                    ...MedicalHistorySeverities.all.map((sev) {
                      return DropdownMenuItem<String?>(
                        value: sev,
                        child: Text(MedicalHistorySeverities.getDisplayName(sev), style: const TextStyle(fontSize: 13.5)),
                      );
                    }),
                  ],
                  onChanged: (val) => setState(() => _severity = val),
                ),
                const SizedBox(height: 12),

                // Onset / Diagnosis Date
                Text(tr('Diagnosis / Onset Date'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _onsetDate ?? DateTime.now(),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _onsetDate = picked);
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.borderSubtle, width: 1.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.medicalBlue),
                        const SizedBox(width: 8),
                        Text(
                          _onsetDate != null
                              ? DateFormat('dd MMM yyyy').format(_onsetDate!)
                              : 'Select date (optional)',
                          style: TextStyle(
                            fontSize: 13,
                            color: _onsetDate != null ? AppColors.textPrimary : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Active Switch
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr('Condition is Active'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Switch(
                      value: _isActive,
                      activeThumbColor: AppColors.medicalBlue,
                      onChanged: (val) => setState(() => _isActive = val),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.medicalBlue,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(tr('Save')),
        ),
      ],
    );
  }
}
