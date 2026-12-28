import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/router/app_router.dart';
import '../../clinical_summary/providers/clinical_report_provider.dart';
import '../../profile/providers/family_profiles_provider.dart';
import '../../voice_intake/views/clinical_voice_intake_sheet.dart';
import '../models/medical_record_model.dart';
import '../providers/appointments_reminders_provider.dart';
import '../providers/medical_records_provider.dart';
import 'appointments_reminders_sheet.dart';

enum _TimelineEventType {
  opdVisit,
  appointment,
  aiSummary,
  labReport,
  prescription,
  document,
}

class _TimelineEntry {
  final String id;
  final _TimelineEventType type;
  final DateTime timestamp;
  final String title;
  final String subtitle;
  final String badge;
  final String status;
  final String? displayTime;
  final bool isFlagged;
  final String? familyMemberId;
  final VoidCallback? onTap;

  const _TimelineEntry({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.status,
    this.displayTime,
    this.isFlagged = false,
    this.familyMemberId,
    this.onTap,
  });

  Color get color {
    if (isFlagged) return AppColors.coralError;
    switch (type) {
      case _TimelineEventType.aiSummary:
        return AppColors.primaryTeal;
      case _TimelineEventType.appointment:
        return AppColors.medicalBlue;
      case _TimelineEventType.opdVisit:
        return const Color(0xFF4F46E5);
      case _TimelineEventType.labReport:
        return const Color(0xFF059669);
      case _TimelineEventType.prescription:
        return const Color(0xFFD97706);
      case _TimelineEventType.document:
        return const Color(0xFF7C3AED);
    }
  }

  IconData get icon {
    switch (type) {
      case _TimelineEventType.aiSummary:
        return Icons.auto_awesome_rounded;
      case _TimelineEventType.appointment:
        return Icons.event_available_rounded;
      case _TimelineEventType.opdVisit:
        return Icons.local_hospital_outlined;
      case _TimelineEventType.labReport:
        return Icons.biotech_rounded;
      case _TimelineEventType.prescription:
        return Icons.medication_outlined;
      case _TimelineEventType.document:
        return Icons.description_outlined;
    }
  }
}

/// Chronological unified timeline combining OPD visits, appointments,
/// AI summaries, lab reports, prescriptions, and uploaded documents.
class UnifiedTimelineView extends ConsumerStatefulWidget {
  final String searchQuery;
  final ValueChanged<LabReport>? onOpenLab;
  final ValueChanged<PrescriptionRecord>? onOpenRx;
  final ValueChanged<MedicalDocument>? onOpenDoc;

  const UnifiedTimelineView({
    super.key,
    required this.searchQuery,
    this.onOpenLab,
    this.onOpenRx,
    this.onOpenDoc,
  });

  @override
  ConsumerState<UnifiedTimelineView> createState() => _UnifiedTimelineViewState();
}

class _UnifiedTimelineViewState extends ConsumerState<UnifiedTimelineView> {
  String _filterType = 'all'; // all | appointment | opd_visit | ai_summary | lab_report | prescription | document

  String _dateHeaderLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return tr('Today');
    if (diff == -1) return tr('Yesterday');
    if (diff == 1) return tr('Tomorrow');
    return DateFormat('dd MMM yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(medicalRecordsProvider);
    final apptState = ref.watch(appointmentsRemindersProvider);
    final report = ref.watch(clinicalReportProvider).currentReport;
    final famState = ref.watch(familyProfilesProvider);
    final memberMap = {for (final m in famState.members) m.id: m};
    final activeMember = famState.activeMember;

    final entries = <_TimelineEntry>[];

    // 1. Appointments
    for (final a in apptState.appointments) {
      entries.add(
        _TimelineEntry(
          id: 'appt-${a.id}',
          type: _TimelineEventType.appointment,
          timestamp: a.appointmentDate,
          title: a.doctorName,
          subtitle: [a.specialty, a.clinicOrHospital]
              .where((e) => e != null && e.isNotEmpty)
              .join(' · '),
          badge: a.visitTypeLabel,
          status: a.statusLabel,
          displayTime: a.appointmentTime,
          familyMemberId: a.familyMemberId,
          onTap: () => showAppointmentsRemindersSheet(context, initialTab: 0),
        ),
      );
    }

    // 2. OPD Visits
    for (final v in records.opdVisits) {
      entries.add(
        _TimelineEntry(
          id: 'visit-${v.id}',
          type: _TimelineEventType.opdVisit,
          timestamp: v.visitDate,
          title: v.chiefComplaints.isNotEmpty ? v.chiefComplaints.join(', ') : v.diagnosis,
          subtitle: '${v.doctorName} · ${v.clinicOrHospital} · ${v.tokenNumber}',
          badge: tr('OPD Visit'),
          status: v.status == OpdVisitStatus.waitingInQueue ? tr('Waiting') : tr('Completed'),
          onTap: () => context.push(AppRoutes.clinicalReport),
        ),
      );
    }

    // 3. Real AI Clinical Summary (skip default placeholder template!)
    final isPlaceholder = report.patientSpokenName == 'Live Patient' &&
        report.tokenNumber == 'Live Voice Intake';
    if (!isPlaceholder) {
      entries.add(
        _TimelineEntry(
          id: 'summary-${report.tokenNumber}',
          type: _TimelineEventType.aiSummary,
          timestamp: report.createdAt,
          title: report.chiefComplaints.isNotEmpty
              ? report.chiefComplaints.join(', ')
              : tr('AI Clinical Summary'),
          subtitle: '${report.tokenNumber} · ${report.provisionalAssessment}',
          badge: tr('AI Summary'),
          status: tr('Ready for Doctor'),
          onTap: () => context.push(AppRoutes.clinicalReport),
        ),
      );
    }

    // 4. Lab Reports
    for (final lab in records.labReports) {
      final hasAbnormal = lab.parameters.any((p) => p.isAbnormal);
      entries.add(
        _TimelineEntry(
          id: 'lab-${lab.id}',
          type: _TimelineEventType.labReport,
          timestamp: lab.testDate,
          title: lab.testName,
          subtitle: '${lab.testCategory} · ${lab.labName}',
          badge: hasAbnormal ? tr('Abnormal Lab') : tr('Lab Report'),
          status: hasAbnormal ? tr('Review Needed') : tr('Normal'),
          isFlagged: hasAbnormal,
          onTap: widget.onOpenLab != null ? () => widget.onOpenLab!(lab) : null,
        ),
      );
    }

    // 5. Prescriptions
    for (final rx in records.prescriptions) {
      entries.add(
        _TimelineEntry(
          id: 'rx-${rx.id}',
          type: _TimelineEventType.prescription,
          timestamp: rx.prescribedDate,
          title: rx.diagnosis.isNotEmpty ? rx.diagnosis : tr('Prescription'),
          subtitle: '${rx.doctorName} · ${rx.medications.length} ${tr('medications')}',
          badge: tr('Prescription'),
          status: tr('Active'),
          onTap: widget.onOpenRx != null ? () => widget.onOpenRx!(rx) : null,
        ),
      );
    }

    // 6. Uploaded Documents
    for (final doc in records.uploadedDocuments) {
      entries.add(
        _TimelineEntry(
          id: 'doc-${doc.id}',
          type: _TimelineEventType.document,
          timestamp: doc.documentDate,
          title: doc.title,
          subtitle: '${doc.category.label} · ${doc.doctorOrLab.isNotEmpty ? doc.doctorOrLab : doc.fileType}',
          badge: tr('Document'),
          status: doc.fileType,
          onTap: widget.onOpenDoc != null ? () => widget.onOpenDoc!(doc) : null,
        ),
      );
    }

    // Filter by search query & category chip
    final q = widget.searchQuery.trim().toLowerCase();
    final filtered = entries.where((e) {
      if (_filterType != 'all') {
        final match = (_filterType == 'appointment' && e.type == _TimelineEventType.appointment) ||
            (_filterType == 'opd_visit' && e.type == _TimelineEventType.opdVisit) ||
            (_filterType == 'ai_summary' && e.type == _TimelineEventType.aiSummary) ||
            (_filterType == 'lab_report' && e.type == _TimelineEventType.labReport) ||
            (_filterType == 'prescription' && e.type == _TimelineEventType.prescription) ||
            (_filterType == 'document' && e.type == _TimelineEventType.document);
        if (!match) return false;
      }
      if (q.isNotEmpty) {
        return e.title.toLowerCase().contains(q) ||
            e.subtitle.toLowerCase().contains(q) ||
            e.badge.toLowerCase().contains(q);
      }
      return true;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    // Group chronologically by calendar date
    final grouped = <String, List<_TimelineEntry>>{};
    for (final entry in filtered) {
      final key = DateFormat('yyyy-MM-dd').format(entry.timestamp);
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeMember != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF59E0B)),
            ),
            child: Text(
              '${tr('Active profile')}: ${activeMember.fullName} (${activeMember.relationshipLabel}) · ${tr('Appointments tagged to this member carry a name badge.')}',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
            ),
          ),

        // Inline Timeline Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(label: tr('Everything'), value: 'all', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('Appointments'), value: 'appointment', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('OPD Visits'), value: 'opd_visit', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('AI Summaries'), value: 'ai_summary', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('Labs'), value: 'lab_report', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('Rx'), value: 'prescription', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
              _FilterChip(label: tr('Docs'), value: 'document', selected: _filterType, onTap: (v) => setState(() => _filterType = v)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              children: [
                const Icon(Icons.timeline_rounded, size: 40, color: AppColors.medicalBlue),
                const SizedBox(height: 10),
                Text(
                  tr('Your Health Timeline Starts Here'),
                  style: AppStyles.heading3.copyWith(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  tr('Record a voice intake, upload a prescription or lab report, or book an appointment — every event appears here in chronological order.'),
                  style: AppStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => ClinicalVoiceIntakeSheet.show(context),
                      icon: const Icon(Icons.mic_rounded, size: 16),
                      label: Text(tr('Start Voice Intake'), style: const TextStyle(fontSize: 12)),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.medicalDocumentUpload),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: Text(tr('Upload Document'), style: const TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showAppointmentsRemindersSheet(context, initialTab: 0),
                      icon: const Icon(Icons.event_available_rounded, size: 16),
                      label: Text(tr('Book Appointment'), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          ...sortedKeys.map((dateKey) {
            final items = grouped[dateKey]!;
            final headerLabel = _dateHeaderLabel(items.first.timestamp);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date Group Header
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 6),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.medicalBlueSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          headerLabel,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.medicalBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(child: Divider(color: AppColors.borderSubtle, height: 1)),
                    ],
                  ),
                ),

                // Vertical Timeline Nodes
                ...items.asMap().entries.map((mapEntry) {
                  final idx = mapEntry.key;
                  final item = mapEntry.value;
                  final isLastInGroup = idx == items.length - 1;
                  final member = item.familyMemberId != null ? memberMap[item.familyMemberId] : null;
                  final timeText = item.displayTime ?? DateFormat('hh:mm a').format(item.timestamp);

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Rail + Node
                        SizedBox(
                          width: 34,
                          child: Column(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: item.color.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: item.color, width: 1.5),
                                ),
                                child: Icon(item.icon, size: 14, color: item.color),
                              ),
                              if (!isLastInGroup)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    margin: const EdgeInsets.symmetric(vertical: 3),
                                    color: AppColors.borderSubtle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Event Card
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: item.onTap,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: item.isFlagged
                                        ? AppColors.coralError.withValues(alpha: 0.5)
                                        : AppColors.borderSubtle,
                                    width: item.isFlagged ? 1.3 : 1,
                                  ),
                                  boxShadow: AppStyles.cardShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: item.color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            item.badge,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: item.color,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            item.status,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        if (member != null) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: member.accentColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              member.fullName.split(' ').first,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: member.accentColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const Spacer(),
                                        Text(
                                          timeText,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.textMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.title,
                                      style: AppStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (item.subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        style: AppStyles.bodySmall.copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          }),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onTap;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 11.5)),
        selected: isSelected,
        onSelected: (_) => onTap(value),
        selectedColor: AppColors.primaryTeal.withValues(alpha: 0.16),
        labelStyle: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primaryTeal : AppColors.textSecondary,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
