import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_config.dart';
import '../../profile/providers/family_profiles_provider.dart';
import '../providers/appointments_reminders_provider.dart';

/// Opens the unified Appointments & Medicine Reminders bottom sheet.
Future<void> showAppointmentsRemindersSheet(
  BuildContext context, {
  int initialTab = 0, // 0 = Appointments, 1 = Reminders
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
              const SizedBox(height: 14),
              Flexible(child: AppointmentsRemindersSheetBody(initialTab: initialTab)),
            ],
          ),
        ),
      ),
    ),
  );
}

class AppointmentsRemindersSheetBody extends ConsumerStatefulWidget {
  final int initialTab;
  const AppointmentsRemindersSheetBody({super.key, this.initialTab = 0});

  @override
  ConsumerState<AppointmentsRemindersSheetBody> createState() => _AppointmentsRemindersSheetBodyState();
}

class _AppointmentsRemindersSheetBodyState extends ConsumerState<AppointmentsRemindersSheetBody> {
  late int _tabIndex; // 0 = Appointments, 1 = Reminders

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appointmentsRemindersProvider);
    final syncLabel = ApiConfig.isMockAuthEnabled ? tr('Saved on device') : tr('Synced with Cloud');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Appointments & Reminders'), style: AppStyles.heading2.copyWith(fontSize: 19)),
                  Text(
                    syncLabel,
                    style: AppStyles.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: ApiConfig.isMockAuthEnabled ? AppColors.textSecondary : AppColors.emeraldSuccess,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr('Close'),
              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Segmented Switcher
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _SegmentButton(
                label: '${tr('Appointments')} (${state.upcomingCount})',
                icon: Icons.event_available_rounded,
                selected: _tabIndex == 0,
                onTap: () => setState(() => _tabIndex = 0),
              ),
              _SegmentButton(
                label: '${tr('Reminders')} (${state.activeReminderCount})',
                icon: Icons.alarm_rounded,
                selected: _tabIndex == 1,
                onTap: () => setState(() => _tabIndex = 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Flexible(
          child: SingleChildScrollView(
            child: _tabIndex == 0 ? const _AppointmentsTab() : const _RemindersTab(),
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected ? AppStyles.cardShadow : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? AppColors.medicalBlue : AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.medicalBlue : AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// Appointments Tab
// =========================================================================

class _AppointmentsTab extends ConsumerStatefulWidget {
  const _AppointmentsTab();

  @override
  ConsumerState<_AppointmentsTab> createState() => _AppointmentsTabState();
}

class _AppointmentsTabState extends ConsumerState<_AppointmentsTab> {
  bool _showForm = false;
  final _doctorCtrl = TextEditingController();
  final _specCtrl = TextEditingController();
  final _clinicCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 30);
  String _visitType = 'opd';

  @override
  void dispose() {
    _doctorCtrl.dispose();
    _specCtrl.dispose();
    _clinicCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay tod) {
    final dt = DateTime(2026, 1, 1, tod.hour, tod.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  String _visitTypeLabel(String v) {
    switch (v) {
      case 'follow_up':
        return tr('Follow-Up');
      case 'teleconsult':
        return tr('Teleconsult');
      case 'lab_test':
        return tr('Lab Test');
      default:
        return tr('OPD');
    }
  }

  Future<void> _saveAppointment() async {
    final docName = _doctorCtrl.text.trim();
    if (docName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please enter doctor or lab name'))),
      );
      return;
    }
    final activeMember = ref.read(familyProfilesProvider).activeMember;
    final saved = await ref.read(appointmentsRemindersProvider.notifier).addAppointment(
          familyMemberId: activeMember?.id,
          doctorName: docName,
          specialty: _specCtrl.text,
          clinicOrHospital: _clinicCtrl.text,
          appointmentDate: _selectedDate,
          appointmentTime: _formatTimeOfDay(_selectedTime),
          visitType: _visitType,
          reason: _reasonCtrl.text,
        );
    if (!mounted) return;
    if (saved != null) {
      _doctorCtrl.clear();
      _specCtrl.clear();
      _clinicCtrl.clear();
      _reasonCtrl.clear();
      setState(() => _showForm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tr('Appointment scheduled with')} ${saved.doctorName}.'),
          backgroundColor: AppColors.emeraldSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appointmentsRemindersProvider);
    final famState = ref.watch(familyProfilesProvider);
    final activeMember = famState.activeMember;
    final memberMap = {for (final m in famState.members) m.id: m};

    final upcoming = state.appointments.where((a) => a.isUpcoming).toList()
      ..sort((a, b) => a.appointmentDate.compareTo(b.appointmentDate));
    final past = state.appointments.where((a) => !a.isUpcoming).toList()
      ..sort((a, b) => b.appointmentDate.compareTo(a.appointmentDate));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              activeMember != null
                  ? '${tr('Booking for')}: ${activeMember.fullName}'
                  : tr('Upcoming & Past Visits'),
              style: AppStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
                color: activeMember != null ? const Color(0xFFB45309) : AppColors.textSecondary,
              ),
            ),
            FilledButton.icon(
              onPressed: () => setState(() => _showForm = !_showForm),
              icon: Icon(_showForm ? Icons.close : Icons.add, size: 16),
              label: Text(_showForm ? tr('Cancel') : tr('Book Appointment'), style: const TextStyle(fontSize: 12)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.medicalBlue,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),

        if (_showForm) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kVisitTypes.map((vt) {
                    final selected = _visitType == vt;
                    return ChoiceChip(
                      label: Text(_visitTypeLabel(vt), style: const TextStyle(fontSize: 11.5)),
                      selected: selected,
                      onSelected: (_) => setState(() => _visitType = vt),
                      selectedColor: AppColors.medicalBlueSoft,
                      checkmarkColor: AppColors.medicalBlue,
                      labelStyle: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.medicalBlue : AppColors.textPrimary,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _doctorCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tr('Doctor or Lab Name *'),
                    hintText: tr('e.g. Dr. Mehta / City Diagnostics'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _specCtrl,
                        decoration: InputDecoration(labelText: tr('Specialty'), hintText: tr('General, ENT...')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _clinicCtrl,
                        decoration: InputDecoration(labelText: tr('Clinic / Hospital'), hintText: tr('Optional')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 30)),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) setState(() => _selectedDate = picked);
                        },
                        icon: const Icon(Icons.calendar_today_rounded, size: 15),
                        label: Text(DateFormat('dd MMM yyyy').format(_selectedDate), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(context: context, initialTime: _selectedTime);
                          if (picked != null) setState(() => _selectedTime = picked);
                        },
                        icon: const Icon(Icons.schedule_rounded, size: 15),
                        label: Text(_formatTimeOfDay(_selectedTime), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reasonCtrl,
                  decoration: InputDecoration(labelText: tr('Reason / Notes'), hintText: tr('e.g. Blood sugar review')),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: state.isSaving ? null : _saveAppointment,
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: Text(tr('Save Appointment')),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),
        if (state.appointments.isEmpty)
          _EmptyCard(
            icon: Icons.event_note_rounded,
            title: tr('No appointments scheduled yet'),
            subtitle: tr('Track upcoming OPD visits, follow-ups, teleconsults & lab bookings for yourself or family.'),
          )
        else ...[
          if (upcoming.isNotEmpty) ...[
            Text('${tr('Upcoming')} (${upcoming.length})', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            ...upcoming.map((a) => _AppointmentCard(
                  appt: a,
                  member: a.familyMemberId != null ? memberMap[a.familyMemberId] : null,
                  onComplete: () => ref.read(appointmentsRemindersProvider.notifier).updateAppointmentStatus(a.id, 'completed'),
                  onCancel: () => ref.read(appointmentsRemindersProvider.notifier).updateAppointmentStatus(a.id, 'cancelled'),
                  onDelete: () => ref.read(appointmentsRemindersProvider.notifier).deleteAppointment(a.id),
                )),
          ],
          if (past.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${tr('Past & Cancelled')} (${past.length})', style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            ...past.map((a) => _AppointmentCard(
                  appt: a,
                  member: a.familyMemberId != null ? memberMap[a.familyMemberId] : null,
                  onDelete: () => ref.read(appointmentsRemindersProvider.notifier).deleteAppointment(a.id),
                )),
          ],
        ],
      ],
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appt;
  final FamilyMember? member;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;
  final VoidCallback onDelete;

  const _AppointmentCard({
    required this.appt,
    this.member,
    this.onComplete,
    this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    Color statusBg;
    switch (appt.status) {
      case 'completed':
        statusColor = AppColors.emeraldSuccess;
        statusBg = AppColors.emeraldBg;
        break;
      case 'cancelled':
        statusColor = AppColors.coralError;
        statusBg = const Color(0xFFFEE2E2);
        break;
      default:
        statusColor = AppColors.medicalBlue;
        statusBg = AppColors.medicalBlueSoft;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                child: Text(appt.statusLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: statusColor)),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                child: Text(appt.visitTypeLabel, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ),
              if (member != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(color: member!.accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                  child: Text(member!.fullName.split(' ').first, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: member!.accentColor)),
                ),
              ],
              const Spacer(),
              IconButton(
                tooltip: tr('Delete'),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralError),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(appt.doctorName, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
          if ((appt.specialty ?? '').isNotEmpty || (appt.clinicOrHospital ?? '').isNotEmpty)
            Text(
              [appt.specialty, appt.clinicOrHospital].where((e) => e != null && e.isNotEmpty).join(' · '),
              style: AppStyles.bodySmall,
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.medicalBlue),
              const SizedBox(width: 4),
              Text(
                '${DateFormat('dd MMM yyyy').format(appt.appointmentDate)} · ${appt.appointmentTime}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.medicalBlue),
              ),
            ],
          ),
          if ((appt.reason ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(appt.reason!, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
          ],
          if (appt.isUpcoming && (onComplete != null || onCancel != null)) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (onComplete != null)
                  OutlinedButton.icon(
                    onPressed: onComplete,
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 15, color: AppColors.emeraldSuccess),
                    label: Text(tr('Mark Completed'), style: const TextStyle(fontSize: 11.5, color: AppColors.emeraldSuccess)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: const Size(0, 30),
                      side: const BorderSide(color: AppColors.emeraldSuccess),
                    ),
                  ),
                const SizedBox(width: 8),
                if (onCancel != null)
                  TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30),
                    ),
                    child: Text(tr('Cancel'), style: const TextStyle(fontSize: 11.5, color: AppColors.coralError)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// =========================================================================
// Reminders Tab
// =========================================================================

class _RemindersTab extends ConsumerStatefulWidget {
  const _RemindersTab();

  @override
  ConsumerState<_RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends ConsumerState<_RemindersTab> {
  bool _showForm = false;
  final _medCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  String _frequency = 'daily';
  String _mealTiming = 'after_food';

  @override
  void dispose() {
    _medCtrl.dispose();
    _dosageCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay tod) => DateFormat('hh:mm a').format(DateTime(2026, 1, 1, tod.hour, tod.minute));

  String _freqLabel(String f) {
    switch (f) {
      case 'twice_daily':
        return tr('Twice Daily');
      case 'thrice_daily':
        return tr('Thrice Daily');
      case 'weekly':
        return tr('Weekly');
      case 'as_needed':
        return tr('As Needed');
      default:
        return tr('Daily');
    }
  }

  String _mealLabel(String m) {
    switch (m) {
      case 'before_food':
        return tr('Before Food');
      case 'with_food':
        return tr('With Food');
      case 'anytime':
        return tr('Anytime');
      default:
        return tr('After Food');
    }
  }

  Future<void> _save() async {
    final med = _medCtrl.text.trim();
    if (med.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Please enter medicine name'))));
      return;
    }
    final activeMember = ref.read(familyProfilesProvider).activeMember;
    final saved = await ref.read(appointmentsRemindersProvider.notifier).addReminder(
          familyMemberId: activeMember?.id,
          medicineName: med,
          dosage: _dosageCtrl.text,
          scheduleTime: _formatTime(_time),
          frequency: _frequency,
          mealTiming: _mealTiming,
          notes: _notesCtrl.text,
        );
    if (!mounted) return;
    if (saved != null) {
      _medCtrl.clear();
      _dosageCtrl.clear();
      _notesCtrl.clear();
      setState(() => _showForm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tr('Reminder added for')} "${saved.medicineName}".'),
          backgroundColor: AppColors.primaryTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appointmentsRemindersProvider);
    final famState = ref.watch(familyProfilesProvider);
    final activeMember = famState.activeMember;
    final memberMap = {for (final m in famState.members) m.id: m};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              activeMember != null ? '${tr('Adding for')}: ${activeMember.fullName}' : tr('Daily Medication Schedule'),
              style: AppStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
                color: activeMember != null ? const Color(0xFFB45309) : AppColors.textSecondary,
              ),
            ),
            FilledButton.icon(
              onPressed: () => setState(() => _showForm = !_showForm),
              icon: Icon(_showForm ? Icons.close : Icons.add_alarm_rounded, size: 16),
              label: Text(_showForm ? tr('Cancel') : tr('Add Reminder'), style: const TextStyle(fontSize: 12)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryTeal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),

        if (_showForm) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _medCtrl,
                        decoration: InputDecoration(labelText: tr('Medicine Name *'), hintText: tr('e.g. Paracetamol 500mg')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _dosageCtrl,
                        decoration: InputDecoration(labelText: tr('Dosage'), hintText: tr('1 tab')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: _time);
                    if (picked != null) setState(() => _time = picked);
                  },
                  icon: const Icon(Icons.schedule_rounded, size: 16),
                  label: Text('${tr('Dose Time')}: ${_formatTime(_time)}'),
                ),
                const SizedBox(height: 8),
                Text(tr('Frequency'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kReminderFrequencies.map((f) {
                    final selected = _frequency == f;
                    return ChoiceChip(
                      label: Text(_freqLabel(f), style: const TextStyle(fontSize: 11)),
                      selected: selected,
                      onSelected: (_) => setState(() => _frequency = f),
                      selectedColor: AppColors.medicalBlueSoft,
                      checkmarkColor: AppColors.medicalBlue,
                      labelStyle: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.medicalBlue : AppColors.textPrimary,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text(tr('Meal Timing'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kMealTimings.map((m) {
                    final selected = _mealTiming == m;
                    return ChoiceChip(
                      label: Text(_mealLabel(m), style: const TextStyle(fontSize: 11)),
                      selected: selected,
                      onSelected: (_) => setState(() => _mealTiming = m),
                      selectedColor: AppColors.emeraldBg,
                      checkmarkColor: AppColors.emeraldSuccess,
                      labelStyle: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.emeraldSuccess : AppColors.textPrimary,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesCtrl,
                  decoration: InputDecoration(labelText: tr('Notes (Optional)'), hintText: tr('e.g. With warm water')),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: state.isSaving ? null : _save,
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: Text(tr('Save Reminder')),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),
        if (state.reminders.isEmpty)
          _EmptyCard(
            icon: Icons.medication_outlined,
            title: tr('No medicine reminders yet'),
            subtitle: tr('Add daily medicines here or tap "Set Reminder" directly on any Prescription.'),
          )
        else
          ...state.reminders.map((r) {
            final member = r.familyMemberId != null ? memberMap[r.familyMemberId] : null;
            final takenTime = r.lastTakenAt != null ? DateFormat('hh:mm a').format(r.lastTakenAt!.toLocal()) : null;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: r.isActive ? Colors.white : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: r.takenToday ? AppColors.emeraldSuccess : AppColors.borderSubtle,
                  width: r.takenToday ? 1.3 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: r.takenToday ? AppColors.emeraldBg : const Color(0xFFFFFBEB),
                        child: Icon(
                          r.takenToday ? Icons.check_circle_rounded : Icons.alarm_rounded,
                          size: 18,
                          color: r.takenToday ? AppColors.emeraldSuccess : AppColors.warningText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.dosage != null ? '${r.medicineName} · ${r.dosage}' : r.medicineName,
                              style: AppStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w700,
                                color: r.isActive ? AppColors.textPrimary : AppColors.textMuted,
                              ),
                            ),
                            Text(
                              '${r.scheduleTime} · ${r.frequencyLabel} · ${r.mealTimingLabel}',
                              style: AppStyles.bodySmall.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: r.isActive,
                        onChanged: (v) => ref.read(appointmentsRemindersProvider.notifier).toggleReminderActive(r.id, v),
                        activeThumbColor: AppColors.primaryTeal,
                      ),
                    ],
                  ),
                  if (member != null || r.notes != null || r.takenToday) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (member != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: member.accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                            child: Text(member.fullName.split(' ').first, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: member.accentColor)),
                          ),
                        if (r.takenToday && takenTime != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.emeraldBg, borderRadius: BorderRadius.circular(6)),
                            child: Text('${tr('Taken today at')} $takenTime', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.emeraldSuccess)),
                          ),
                        if (r.notes != null)
                          Text(r.notes!, style: AppStyles.bodySmall.copyWith(fontSize: 11, fontStyle: FontStyle.italic)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: r.isActive
                            ? () => ref.read(appointmentsRemindersProvider.notifier).markReminderTaken(r.id)
                            : null,
                        icon: Icon(r.takenToday ? Icons.done_all_rounded : Icons.check_rounded, size: 15),
                        label: Text(r.takenToday ? tr('Log Another Dose') : tr('Mark Taken'), style: const TextStyle(fontSize: 11.5)),
                        style: FilledButton.styleFrom(
                          backgroundColor: r.takenToday ? AppColors.medicalBlue : AppColors.emeraldSuccess,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          minimumSize: const Size(0, 32),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: tr('Delete'),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralError),
                        onPressed: () => ref.read(appointmentsRemindersProvider.notifier).deleteReminder(r.id),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCard({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(title, style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(subtitle, style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
