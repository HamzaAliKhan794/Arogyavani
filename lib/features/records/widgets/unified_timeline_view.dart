import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/constants/app_styles.dart';
import '../../../core/network/api_config.dart';
import '../../../core/router/app_router.dart';
import '../../auth/providers/auth_provider.dart';
import '../../clinical_summary/providers/clinical_report_provider.dart';
import '../../profile/providers/family_profiles_provider.dart';
import '../../voice_intake/views/clinical_voice_intake_sheet.dart';
import '../models/medical_record_model.dart';
import '../providers/appointments_reminders_provider.dart';
import '../providers/medical_records_provider.dart';
import '../providers/unified_timeline_provider.dart';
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
/// Hydrates directly from `GET /api/v1/patient/timeline` in real-auth mode.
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

  _TimelineEventType _typeFromString(String raw) {
    switch (raw) {
      case 'appointment':
        return _TimelineEventType.appointment;
      case 'opd_visit':
        return _TimelineEventType.opdVisit;
      case 'ai_summary':
        return _TimelineEventType.aiSummary;
      case 'lab_report':
        return _TimelineEventType.labReport;
      case 'prescription':
        return _TimelineEventType.prescription;
      default:
        return _TimelineEventType.document;
    }
  }

  String _statusDisplay(String raw) {
    switch (raw.toLowerCase()) {
      case 'scheduled':
        return tr('Scheduled');
      case 'checked_in':
        return tr('Checked In');
      case 'completed':
        return tr('Completed');
      case 'cancelled':
        return tr('Cancelled');
      case 'active':
        return tr('Active');
      case 'ai_draft':
        return tr('AI Draft');
      case 'doctor_reviewed':
        return tr('Reviewed');
      case 'finalized':
        return tr('Finalized');
      case 'unreviewed':
      case 'unreviewed_extraction':
        return tr('Review Needed');
      case 'verified':
        return tr('Verified');
      case 'in_progress':
        return tr('Waiting');
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isRealAuth = !ApiConfig.isMockAuthEnabled && authState.isAuthenticated;
    final cloudState = ref.watch(unifiedTimelineProvider);

    // Ensure initial cloud fetch fires once when authenticated
    if (isRealAuth && !cloudState.hasLoaded && !cloudState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(unifiedTimelineProvider.notifier).loadTimeline();
      });
    }

    final records = ref.watch(medicalRecordsProvider);
    final apptState = ref.watch(appointmentsRemindersProvider);
    final report = ref.watch(clinicalReportProvider).currentReport;
    final famState = ref.watch(familyProfilesProvider);
    final memberMap = {for (final m in famState.members) m.id: m};
    final activeMember = famState.activeMember;

    final entries = <_TimelineEntry>[];
    final cloudRecordIds = <String>{};

    // 0. Hydrate server-side events from GET /api/v1/patient/timeline in real-auth mode
    if (isRealAuth) {
      for (final ev in cloudState.events) {
        final recId = ev.recordId;
        if (recId != null) {
          cloudRecordIds.add('${ev.eventType}:$recId');
        }
        final eventType = _typeFromString(ev.eventType);
        VoidCallback? onTap;
        switch (eventType) {
          case _TimelineEventType.aiSummary:
            onTap = () {
              final target = (recId != null && recId.isNotEmpty)
                  ? '${AppRoutes.clinicalReport}?summary_id=$recId'
                  : AppRoutes.clinicalReport;
              context.push(target);
            };
            break;
          case _TimelineEventType.opdVisit:
            onTap = () => context.push(AppRoutes.clinicalReport);
            break;
          case _TimelineEventType.appointment:
            onTap = () => showAppointmentsRemindersSheet(context, initialTab: 0);
            break;
          case _TimelineEventType.labReport:
            onTap = () {
              final match = records.labReports.where((l) => l.id == recId);
              if (match.isNotEmpty && widget.onOpenLab != null) {
                widget.onOpenLab!(match.first);
              } else {
                context.push(AppRoutes.labReports);
              }
            };
            break;
          case _TimelineEventType.prescription:
            onTap = () {
              final match = records.prescriptions.where((p) => p.id == recId);
              if (match.isNotEmpty && widget.onOpenRx != null) {
                widget.onOpenRx!(match.first);
              } else {
                context.push(AppRoutes.prescriptionRecords);
              }
            };
            break;
          case _TimelineEventType.document:
            onTap = () {
              final match = records.uploadedDocuments.where((d) => d.id == recId);
              if (match.isNotEmpty && widget.onOpenDoc != null) {
                widget.onOpenDoc!(match.first);
              } else {
                ref.read(medicalRecordsProvider.notifier).setSelectedCategory('Uploaded Docs');
              }
            };
            break;
        }

        final metaTime = ev.metadata['appointment_time']?.toString();
        entries.add(
          _TimelineEntry(
            id: 'cloud-${ev.id}',
            type: eventType,
            timestamp: ev.timestamp,
            title: ev.title,
            subtitle: ev.subtitle,
            badge: tr(ev.badge),
            status: _statusDisplay(ev.status),
            displayTime: (metaTime != null && metaTime.isNotEmpty) ? metaTime : null,
            isFlagged: ev.isFlagged,
            familyMemberId: ev.familyMemberId,
            onTap: onTap,
          ),
        );
      }
    }

    // 1. Appointments (skip if already hydrated from cloud)
    for (final a in apptState.appointments) {
      if (cloudRecordIds.contains('appointment:${a.id}')) continue;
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

    // 2. OPD Visits (skip if already hydrated from cloud)
    for (final v in records.opdVisits) {
      if (cloudRecordIds.contains('opd_visit:${v.id}')) continue;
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

    // 3. Real AI Clinical Summary (skip placeholder template & avoid duplicating cloud summaries)
    final isPlaceholder = report.patientSpokenName == 'Live Patient' &&
        report.tokenNumber == 'Live Voice Intake';
    final hasCloudSummary = cloudState.events.any((e) => e.eventType == 'ai_summary');
    if (!isPlaceholder && !hasCloudSummary) {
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

    // 4. Lab Reports (skip if already hydrated from cloud)
    for (final lab in records.labReports) {
      if (cloudRecordIds.contains('lab_report:${lab.id}')) continue;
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

    // 5. Prescriptions (skip if already hydrated from cloud)
    for (final rx in records.prescriptions) {
      if (cloudRecordIds.contains('prescription:${rx.id}')) continue;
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

    // 6. Uploaded Documents (skip if already hydrated from cloud)
    for (final doc in records.uploadedDocuments) {
      if (cloudRecordIds.contains('document:${doc.id}')) continue;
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
        // Real-auth cloud timeline sync status strip
        if (isRealAuth)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cloudState.error != null ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: cloudState.error != null ? const Color(0xFFF59E0B) : const Color(0xFFBBF7D0),
              ),
            ),
            child: Row(
              children: [
                if (cloudState.isLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.emeraldSuccess),
                  )
                else
                  Icon(
                    cloudState.error != null ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                    size: 16,
                    color: cloudState.error != null ? const Color(0xFFD97706) : AppColors.emeraldSuccess,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cloudState.isLoading
                        ? tr('Syncing timeline...')
                        : (cloudState.error != null
                            ? tr(cloudState.error!)
                            : '${tr('Synced with Cloud')}${cloudState.lastSyncedAt != null ? ' · ${DateFormat('hh:mm a').format(cloudState.lastSyncedAt!)}' : ''}'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cloudState.error != null ? const Color(0xFF92400E) : AppColors.emeraldSuccess,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: cloudState.isLoading
                      ? null
                      : () => ref.read(unifiedTimelineProvider.notifier).loadTimeline(),
                  icon: const Icon(Icons.refresh_rounded, size: 15),
                  label: Text(
                    cloudState.error != null ? tr('Retry') : tr('Refresh'),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: const Size(0, 28),
                    foregroundColor: cloudState.error != null ? const Color(0xFFB45309) : AppColors.emeraldSuccess,
                  ),
                ),
              ],
            ),
          ),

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

        if (isRealAuth && cloudState.isLoading && filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (filtered.isEmpty)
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
        checkmarkColor: AppColors.primaryTeal,
        labelStyle: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primaryTeal : AppColors.textSecondary,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
