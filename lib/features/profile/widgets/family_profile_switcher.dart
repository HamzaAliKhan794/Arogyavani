import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/family_profiles_provider.dart';

/// Compact profile switcher pill displayed on the Patient Dashboard header.
class FamilyProfileSwitcherPill extends ConsumerWidget {
  const FamilyProfileSwitcherPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final famState = ref.watch(familyProfilesProvider);
    final active = famState.activeMember;
    final authName = ref.watch(authProvider).userName;
    final selfShort = authName.trim().isNotEmpty ? authName.trim().split(' ').first : 'Self';

    final isProxy = active != null;
    final label = isProxy ? '${active.fullName.split(' ').first} (${active.relationshipLabel})' : selfShort;
    final bgColor = isProxy ? const Color(0xFFFFF7ED) : AppColors.medicalBlueSoft;
    final borderColor = isProxy ? const Color(0xFFF59E0B) : AppColors.medicalBlue.withValues(alpha: 0.25);
    final fgColor = isProxy ? const Color(0xFFB45309) : AppColors.medicalBlue;

    return InkWell(
      onTap: () => showFamilySwitcherSheet(context, ref),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor, width: 1.1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isProxy ? active.icon : Icons.family_restroom_rounded,
              size: 15,
              color: fgColor,
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: fgColor),
          ],
        ),
      ),
    );
  }
}

/// Contextual clinical safety banner when viewing or logging data for a family member.
class FamilyProxyBanner extends ConsumerWidget {
  const FamilyProxyBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(familyProfilesProvider).activeMember;
    if (active == null) return const SizedBox.shrink();

    final hasAllergies = active.allergies != null && active.allergies!.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.1),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: active.accentColor.withValues(alpha: 0.14),
            child: Icon(active.icon, color: active.accentColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${tr('Managing profile for')}: ${active.fullName} (${active.relationshipLabel})',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  hasAllergies
                      ? '${active.shortSummary} · ${tr('Allergies')}: ${active.allergies}'
                      : '${active.shortSummary} · ${tr('Voice intakes & appointments will tag this member.')}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFB45309),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => ref.read(familyProfilesProvider.notifier).selectActiveMember(null),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF92400E),
              backgroundColor: Colors.white.withValues(alpha: 0.8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            child: Text(
              tr('Switch to Self'),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Embedded Family Profiles management card for Patient Profile screen.
class FamilyProfilesCard extends ConsumerWidget {
  const FamilyProfilesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final famState = ref.watch(familyProfilesProvider);
    final members = famState.members;
    final activeId = famState.activeMemberId;

    return Container(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDF2F8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.family_restroom_rounded, color: Color(0xFFDB2777), size: 19),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Family Profiles'),
                            style: AppStyles.heading3.copyWith(fontSize: 15),
                          ),
                          Text(
                            tr('Manage parents, spouse & children on one phone'),
                            style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => showFamilyMemberFormSheet(context, ref),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                label: Text(tr('Add'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (members.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Text(
                tr('No family members added yet. Add Mom, Dad, or a child to track appointments, allergies & reminders separately.'),
                style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
            )
          else
            ...members.map((m) {
              final isSelected = activeId == m.id;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? const Color(0xFFF59E0B) : AppColors.borderSubtle,
                    width: isSelected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: m.accentColor.withValues(alpha: 0.14),
                      child: Icon(m.icon, size: 19, color: m.accentColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.fullName,
                                  style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: m.accentColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  m.relationshipLabel,
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: m.accentColor),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            m.allergies != null ? '${m.shortSummary} · ${tr('Allergy')}: ${m.allergies}' : m.shortSummary,
                            style: AppStyles.bodySmall.copyWith(fontSize: 11.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.read(familyProfilesProvider.notifier).selectActiveMember(isSelected ? null : m.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isSelected
                                ? tr('Switched back to your own profile (Self).')
                                : '${tr('Now managing profile for')} ${m.fullName} (${m.relationshipLabel}).'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text(
                        isSelected ? tr('Active') : tr('Switch'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? const Color(0xFFB45309) : AppColors.medicalBlue,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('Edit'),
                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                      onPressed: () => showFamilyMemberFormSheet(context, ref, existing: m),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Bottom sheet allowing instant switching between Self and any Family Member.
Future<void> showFamilySwitcherSheet(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => Consumer(
      builder: (ctx, innerRef, _) {
        final famState = innerRef.watch(familyProfilesProvider);
        final authName = innerRef.watch(authProvider).userName;
        final selfName = authName.trim().isNotEmpty ? authName.trim() : 'Primary Account';
        final activeId = famState.activeMemberId;

        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.80),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: const BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Switch Family Profile'), style: AppStyles.heading2.copyWith(fontSize: 19)),
                        Text(
                          tr('Choose who you are booking or logging for'),
                          style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        showFamilyMemberFormSheet(context, ref);
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                      label: Text(tr('Add'), style: const TextStyle(fontSize: 12.5)),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryTeal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      // Self (Primary Account)
                      _SwitcherTile(
                        title: '$selfName (${tr('Self')})',
                        subtitle: tr('Primary Account Holder'),
                        icon: Icons.person_rounded,
                        accentColor: AppColors.medicalBlue,
                        isSelected: activeId == null,
                        onTap: () {
                          innerRef.read(familyProfilesProvider.notifier).selectActiveMember(null);
                          Navigator.pop(sheetCtx);
                        },
                      ),
                      const SizedBox(height: 8),
                      if (famState.members.isEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Text(
                            tr('Tap "+ Add" to add Mom, Dad, Spouse, or Child under this account.'),
                            style: AppStyles.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ...famState.members.map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _SwitcherTile(
                              title: m.fullName,
                              subtitle: m.allergies != null
                                  ? '${m.relationshipLabel} · ${m.shortSummary} · ⚠ ${m.allergies}'
                                  : '${m.relationshipLabel} · ${m.shortSummary}',
                              icon: m.icon,
                              accentColor: m.accentColor,
                              isSelected: activeId == m.id,
                              onTap: () {
                                innerRef.read(familyProfilesProvider.notifier).selectActiveMember(m.id);
                                Navigator.pop(sheetCtx);
                              },
                              onEdit: () {
                                Navigator.pop(sheetCtx);
                                showFamilyMemberFormSheet(context, ref, existing: m);
                              },
                              onDelete: () async {
                                final ok = await _confirmDeleteMember(sheetCtx, m);
                                if (ok) {
                                  await innerRef.read(familyProfilesProvider.notifier).deleteMember(m.id);
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _SwitcherTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _SwitcherTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected ? accentColor.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? accentColor : AppColors.borderSubtle,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: accentColor.withValues(alpha: 0.14),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: tr('Edit'),
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                onPressed: onEdit,
              ),
            if (onDelete != null)
              IconButton(
                tooltip: tr('Delete'),
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralError),
                onPressed: onDelete,
              ),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: isSelected ? accentColor : AppColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> _confirmDeleteMember(BuildContext context, FamilyMember member) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(tr('Remove Family Member?')),
      content: Text(
        'Remove "${member.fullName}" (${member.relationshipLabel})? Existing primary account records remain intact.',
        style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.coralError),
          child: Text(tr('Remove')),
        ),
      ],
    ),
  );
  return res == true;
}

/// Modal form to create or edit a Family Member profile.
Future<void> showFamilyMemberFormSheet(
  BuildContext context,
  WidgetRef ref, {
  FamilyMember? existing,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FamilyMemberFormSheet(existing: existing),
  );
}

class _FamilyMemberFormSheet extends ConsumerStatefulWidget {
  final FamilyMember? existing;
  const _FamilyMemberFormSheet({this.existing});

  @override
  ConsumerState<_FamilyMemberFormSheet> createState() => _FamilyMemberFormSheetState();
}

class _FamilyMemberFormSheetState extends ConsumerState<_FamilyMemberFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _allergiesCtrl;
  late final TextEditingController _conditionsCtrl;
  late final TextEditingController _abhaCtrl;
  late String _relationship;
  late String _gender;
  String? _bloodGroup;
  bool _switchToNew = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.fullName ?? '');
    _ageCtrl = TextEditingController(text: e?.age?.toString() ?? '');
    _allergiesCtrl = TextEditingController(text: e?.allergies ?? '');
    _conditionsCtrl = TextEditingController(text: e?.chronicConditions ?? '');
    _abhaCtrl = TextEditingController(text: e?.abhaNumber ?? '');
    _relationship = e?.relationshipType ?? 'mother';
    _gender = e?.gender ?? 'female';
    _bloodGroup = e?.bloodGroup;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _allergiesCtrl.dispose();
    _conditionsCtrl.dispose();
    _abhaCtrl.dispose();
    super.dispose();
  }

  String _relLabel(String code) {
    switch (code) {
      case 'mother':
        return tr('Mother');
      case 'father':
        return tr('Father');
      case 'spouse':
        return tr('Spouse');
      case 'child':
        return tr('Child');
      case 'sibling':
        return tr('Sibling');
      case 'grandparent':
        return tr('Grandparent');
      default:
        return tr('Other');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final parsedAge = int.tryParse(_ageCtrl.text.trim());
    final notifier = ref.read(familyProfilesProvider.notifier);

    FamilyMember? result;
    if (widget.existing != null) {
      result = await notifier.updateMember(
        widget.existing!.id,
        fullName: _nameCtrl.text,
        relationshipType: _relationship,
        age: parsedAge,
        gender: _gender,
        bloodGroup: _bloodGroup,
        allergies: _allergiesCtrl.text,
        chronicConditions: _conditionsCtrl.text,
        abhaNumber: _abhaCtrl.text,
      );
    } else {
      result = await notifier.addMember(
        fullName: _nameCtrl.text,
        relationshipType: _relationship,
        age: parsedAge,
        gender: _gender,
        bloodGroup: _bloodGroup,
        allergies: _allergiesCtrl.text,
        chronicConditions: _conditionsCtrl.text,
        abhaNumber: _abhaCtrl.text,
        switchToNew: _switchToNew,
      );
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    if (result != null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.existing != null
              ? '${tr('Updated profile')}: ${result.fullName}'
              : '${tr('Added family member')}: ${result.fullName} (${result.relationshipLabel})'),
          backgroundColor: AppColors.emeraldSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final err = ref.read(familyProfilesProvider).error ?? 'Could not save family profile.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.coralError),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        decoration: const BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isEdit ? tr('Edit Family Member') : tr('Add Family Member'),
                    style: AppStyles.heading2.copyWith(fontSize: 19),
                  ),
                  Text(
                    tr('Keep allergies, appointments & reminders separate for each person.'),
                    style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),

                  // Relationship Chips
                  Text(tr('Relationship'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kFamilyRelationships.map((rel) {
                      final selected = _relationship == rel;
                      return ChoiceChip(
                        label: Text(_relLabel(rel)),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _relationship = rel;
                            if (!isEdit) {
                              if (rel == 'mother') _gender = 'female';
                              if (rel == 'father') _gender = 'male';
                            }
                          });
                        },
                        selectedColor: AppColors.medicalBlueSoft,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? AppColors.medicalBlue : AppColors.textPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: tr('Full Name *'),
                      hintText: tr('e.g. Sunita Devi'),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter full name' : null,
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Age (yrs)'),
                            hintText: '58',
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            final n = int.tryParse(v.trim());
                            if (n == null || n < 0 || n > 130) return '0–130';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: _gender,
                          decoration: InputDecoration(labelText: tr('Gender')),
                          items: [
                            DropdownMenuItem(value: 'female', child: Text(tr('Female'))),
                            DropdownMenuItem(value: 'male', child: Text(tr('Male'))),
                            DropdownMenuItem(value: 'other', child: Text(tr('Other'))),
                            DropdownMenuItem(value: 'undisclosed', child: Text(tr('Undisclosed'))),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _gender = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Text(tr('Blood Group (Optional)'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kBloodGroups.map((bg) {
                      final selected = _bloodGroup == bg;
                      return ChoiceChip(
                        label: Text(bg, style: const TextStyle(fontSize: 12)),
                        selected: selected,
                        onSelected: (on) => setState(() => _bloodGroup = on ? bg : null),
                        selectedColor: const Color(0xFFFEE2E2),
                        labelStyle: TextStyle(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? AppColors.coralError : AppColors.textPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _allergiesCtrl,
                    decoration: InputDecoration(
                      labelText: tr('Known Allergies (Optional)'),
                      hintText: tr('e.g. Penicillin, Sulfa drugs, Peanuts'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _conditionsCtrl,
                    decoration: InputDecoration(
                      labelText: tr('Chronic Conditions (Optional)'),
                      hintText: tr('e.g. Hypertension, Type 2 Diabetes'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _abhaCtrl,
                    decoration: InputDecoration(
                      labelText: tr('ABHA Number (Optional)'),
                      hintText: 'XX-XXXX-XXXX-XXXX',
                    ),
                  ),
                  if (!isEdit) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tr('Switch to this profile immediately'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      value: _switchToNew,
                      onChanged: (v) => setState(() => _switchToNew = v),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(isEdit ? tr('Save Changes') : tr('Add Family Member')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryTeal,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
