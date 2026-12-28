import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../auth/models/auth_state.dart';
import '../../auth/providers/auth_provider.dart';

const List<String> kVisitTypes = ['opd', 'follow_up', 'teleconsult', 'lab_test'];
const List<String> kReminderFrequencies = ['daily', 'twice_daily', 'thrice_daily', 'weekly', 'as_needed'];
const List<String> kMealTimings = ['before_food', 'after_food', 'with_food', 'anytime'];

@immutable
class AppointmentModel {
  final String id;
  final String? familyMemberId;
  final String doctorName;
  final String? specialty;
  final String? clinicOrHospital;
  final DateTime appointmentDate;
  final String appointmentTime;
  final String visitType; // opd | follow_up | teleconsult | lab_test
  final String? reason;
  final String? tokenNumber;
  final String status; // scheduled | checked_in | completed | cancelled
  final DateTime createdAt;

  const AppointmentModel({
    required this.id,
    this.familyMemberId,
    required this.doctorName,
    this.specialty,
    this.clinicOrHospital,
    required this.appointmentDate,
    required this.appointmentTime,
    this.visitType = 'opd',
    this.reason,
    this.tokenNumber,
    this.status = 'scheduled',
    required this.createdAt,
  });

  bool get isUpcoming => status == 'scheduled' || status == 'checked_in';

  String get visitTypeLabel {
    switch (visitType) {
      case 'follow_up':
        return tr('Follow-Up');
      case 'teleconsult':
        return tr('Teleconsult');
      case 'lab_test':
        return tr('Lab Test');
      default:
        return tr('OPD Visit');
    }
  }

  String get statusLabel {
    switch (status) {
      case 'checked_in':
        return tr('Checked In');
      case 'completed':
        return tr('Completed');
      case 'cancelled':
        return tr('Cancelled');
      default:
        return tr('Scheduled');
    }
  }

  AppointmentModel copyWith({
    String? status,
    String? tokenNumber,
    String? doctorName,
    String? specialty,
    String? clinicOrHospital,
    DateTime? appointmentDate,
    String? appointmentTime,
    String? visitType,
    String? reason,
  }) {
    return AppointmentModel(
      id: id,
      familyMemberId: familyMemberId,
      doctorName: doctorName ?? this.doctorName,
      specialty: specialty ?? this.specialty,
      clinicOrHospital: clinicOrHospital ?? this.clinicOrHospital,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      appointmentTime: appointmentTime ?? this.appointmentTime,
      visitType: visitType ?? this.visitType,
      reason: reason ?? this.reason,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    final dateStr = (json['appointment_date'] ?? json['appointmentDate'] ?? '').toString();
    return AppointmentModel(
      id: (json['id'] ?? '').toString(),
      familyMemberId: _nullIfBlank(json['family_member_id'] ?? json['familyMemberId']),
      doctorName: (json['doctor_name'] ?? json['doctorName'] ?? '').toString(),
      specialty: _nullIfBlank(json['specialty']),
      clinicOrHospital: _nullIfBlank(json['clinic_or_hospital'] ?? json['clinicOrHospital']),
      appointmentDate: DateTime.tryParse(dateStr) ?? DateTime.now(),
      appointmentTime: (json['appointment_time'] ?? json['appointmentTime'] ?? '10:00 AM').toString(),
      visitType: (json['visit_type'] ?? json['visitType'] ?? 'opd').toString(),
      reason: _nullIfBlank(json['reason']),
      tokenNumber: _nullIfBlank(json['token_number'] ?? json['tokenNumber']),
      status: (json['status'] ?? 'scheduled').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'family_member_id': familyMemberId,
      'doctor_name': doctorName.trim(),
      'specialty': _nullIfBlank(specialty),
      'clinic_or_hospital': _nullIfBlank(clinicOrHospital),
      'appointment_date': DateFormat('yyyy-MM-dd').format(appointmentDate),
      'appointment_time': appointmentTime.trim(),
      'visit_type': visitType,
      'reason': _nullIfBlank(reason),
      'token_number': _nullIfBlank(tokenNumber),
      'status': status,
    };
  }

  Map<String, dynamic> toLocalJson() => {
        'id': id,
        ...toApiJson(),
        'created_at': createdAt.toIso8601String(),
      };
}

@immutable
class MedicineReminderModel {
  final String id;
  final String? familyMemberId;
  final String medicineName;
  final String? dosage;
  final String scheduleTime;
  final String frequency; // daily | twice_daily | thrice_daily | weekly | as_needed
  final String mealTiming; // before_food | after_food | with_food | anytime
  final String? notes;
  final bool isActive;
  final DateTime? lastTakenAt;
  final DateTime createdAt;

  const MedicineReminderModel({
    required this.id,
    this.familyMemberId,
    required this.medicineName,
    this.dosage,
    this.scheduleTime = '08:00 AM',
    this.frequency = 'daily',
    this.mealTiming = 'after_food',
    this.notes,
    this.isActive = true,
    this.lastTakenAt,
    required this.createdAt,
  });

  bool get takenToday {
    if (lastTakenAt == null) return false;
    final now = DateTime.now();
    final t = lastTakenAt!.toLocal();
    return t.year == now.year && t.month == now.month && t.day == now.day;
  }

  String get frequencyLabel {
    switch (frequency) {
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

  String get mealTimingLabel {
    switch (mealTiming) {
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

  MedicineReminderModel copyWith({
    bool? isActive,
    DateTime? lastTakenAt,
    String? medicineName,
    String? dosage,
    String? scheduleTime,
    String? frequency,
    String? mealTiming,
    String? notes,
  }) {
    return MedicineReminderModel(
      id: id,
      familyMemberId: familyMemberId,
      medicineName: medicineName ?? this.medicineName,
      dosage: dosage ?? this.dosage,
      scheduleTime: scheduleTime ?? this.scheduleTime,
      frequency: frequency ?? this.frequency,
      mealTiming: mealTiming ?? this.mealTiming,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      lastTakenAt: lastTakenAt ?? this.lastTakenAt,
      createdAt: createdAt,
    );
  }

  factory MedicineReminderModel.fromJson(Map<String, dynamic> json) {
    final lastTakenRaw = json['last_taken_at'] ?? json['lastTakenAt'];
    return MedicineReminderModel(
      id: (json['id'] ?? '').toString(),
      familyMemberId: _nullIfBlank(json['family_member_id'] ?? json['familyMemberId']),
      medicineName: (json['medicine_name'] ?? json['medicineName'] ?? '').toString(),
      dosage: _nullIfBlank(json['dosage']),
      scheduleTime: (json['schedule_time'] ?? json['scheduleTime'] ?? '08:00 AM').toString(),
      frequency: (json['frequency'] ?? 'daily').toString(),
      mealTiming: (json['meal_timing'] ?? json['mealTiming'] ?? 'after_food').toString(),
      notes: _nullIfBlank(json['notes']),
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : (json['isActive'] is bool ? json['isActive'] as bool : true),
      lastTakenAt: lastTakenRaw != null ? DateTime.tryParse(lastTakenRaw.toString()) : null,
      createdAt: DateTime.tryParse((json['created_at'] ?? json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'family_member_id': familyMemberId,
      'medicine_name': medicineName.trim(),
      'dosage': _nullIfBlank(dosage),
      'schedule_time': scheduleTime.trim(),
      'frequency': frequency,
      'meal_timing': mealTiming,
      'notes': _nullIfBlank(notes),
      'is_active': isActive,
    };
  }

  Map<String, dynamic> toLocalJson() => {
        'id': id,
        ...toApiJson(),
        'last_taken_at': lastTakenAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };
}

String? _nullIfBlank(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}

@immutable
class AppointmentsRemindersState {
  final List<AppointmentModel> appointments;
  final List<MedicineReminderModel> reminders;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  const AppointmentsRemindersState({
    this.appointments = const [],
    this.reminders = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  int get upcomingCount => appointments.where((a) => a.isUpcoming).length;
  int get activeReminderCount => reminders.where((r) => r.isActive).length;

  AppointmentsRemindersState copyWith({
    List<AppointmentModel>? appointments,
    List<MedicineReminderModel>? reminders,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearError = false,
  }) {
    return AppointmentsRemindersState(
      appointments: appointments ?? this.appointments,
      reminders: reminders ?? this.reminders,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AppointmentsRemindersNotifier extends Notifier<AppointmentsRemindersState> {
  static const _apptKey = 'appointments_v2';
  static const _remKey = 'medicine_reminders_v2';
  static const _legacyRemKey = 'reminders';

  bool get _useRemoteApi {
    final auth = ref.read(authProvider);
    return !ApiConfig.isMockAuthEnabled && auth.isAuthenticated;
  }

  @override
  AppointmentsRemindersState build() {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!ApiConfig.isMockAuthEnabled && next.isAuthenticated && !(prev?.isAuthenticated ?? false)) {
        syncFromApi();
      }
    });

    final appts = _restoreAppointments();
    final rems = _restoreReminders();

    if (!ApiConfig.isMockAuthEnabled && ref.read(authProvider).isAuthenticated) {
      Future.microtask(syncFromApi);
    }

    return AppointmentsRemindersState(appointments: appts, reminders: rems);
  }

  List<AppointmentModel> _restoreAppointments() {
    final raw = LocalStorageBridge.load(_apptKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(AppointmentModel.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  List<MedicineReminderModel> _restoreReminders() {
    final raw = LocalStorageBridge.load(_remKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        return (jsonDecode(raw) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(MedicineReminderModel.fromJson)
            .toList();
      } catch (_) {}
    }

    // One-time seamless migration from legacy string reminders
    final legacyRaw = LocalStorageBridge.load(_legacyRemKey);
    if (legacyRaw != null && legacyRaw.isNotEmpty) {
      try {
        final decoded = (jsonDecode(legacyRaw) as List<dynamic>).map((e) => e.toString()).toList();
        if (decoded.isNotEmpty) {
          final migrated = decoded.asMap().entries.map((entry) {
            final parts = entry.value.split('·');
            return MedicineReminderModel(
              id: 'rem-legacy-${entry.key}-${DateTime.now().millisecondsSinceEpoch}',
              medicineName: parts.first.trim(),
              scheduleTime: parts.length > 1 ? parts[1].trim() : '08:00 AM',
              createdAt: DateTime.now(),
            );
          }).toList();
          _persistReminders(migrated);
          return migrated;
        }
      } catch (_) {}
    }
    return const [];
  }

  void _persistAppointments(List<AppointmentModel> list) {
    try {
      LocalStorageBridge.save(_apptKey, jsonEncode(list.map((a) => a.toLocalJson()).toList()));
    } catch (_) {}
  }

  void _persistReminders(List<MedicineReminderModel> list) {
    try {
      LocalStorageBridge.save(_remKey, jsonEncode(list.map((r) => r.toLocalJson()).toList()));
    } catch (_) {}
  }

  Future<void> syncFromApi() async {
    if (!_useRemoteApi) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final client = ref.read(apiClientProvider);
      final apptRes = await client.get<Map<String, dynamic>>('/api/v1/patient/appointments');
      final remRes = await client.get<Map<String, dynamic>>('/api/v1/patient/reminders');
      final apptBody = apptRes.data ?? const <String, dynamic>{};
      final remBody = remRes.data ?? const <String, dynamic>{};
      final appts = (apptBody['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AppointmentModel.fromJson)
          .toList();
      final rems = (remBody['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MedicineReminderModel.fromJson)
          .toList();
      _persistAppointments(appts);
      _persistReminders(rems);
      state = state.copyWith(appointments: appts, reminders: rems, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not sync with cloud. Showing locally saved items.',
      );
    }
  }

  // -------------------- Appointments CRUD --------------------

  Future<AppointmentModel?> addAppointment({
    String? familyMemberId,
    required String doctorName,
    String? specialty,
    String? clinicOrHospital,
    required DateTime appointmentDate,
    required String appointmentTime,
    String visitType = 'opd',
    String? reason,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final draft = AppointmentModel(
      id: 'appt-${DateTime.now().millisecondsSinceEpoch}',
      familyMemberId: familyMemberId,
      doctorName: doctorName.trim(),
      specialty: _nullIfBlank(specialty),
      clinicOrHospital: _nullIfBlank(clinicOrHospital),
      appointmentDate: appointmentDate,
      appointmentTime: appointmentTime.trim(),
      visitType: visitType,
      reason: _nullIfBlank(reason),
      status: 'scheduled',
      createdAt: DateTime.now(),
    );
    try {
      AppointmentModel saved = draft;
      if (_useRemoteApi) {
        final client = ref.read(apiClientProvider);
        final res = await client.post<Map<String, dynamic>>(
          '/api/v1/patient/appointments',
          data: draft.toApiJson(),
        );
        final payload = res.data;
        if (payload != null) {
          saved = AppointmentModel.fromJson(payload);
        }
      }
      final updated = [saved, ...state.appointments];
      _persistAppointments(updated);
      state = state.copyWith(appointments: updated, isSaving: false);
      return saved;
    } catch (_) {
      state = state.copyWith(isSaving: false, error: 'Failed to save appointment.');
      return null;
    }
  }

  Future<void> updateAppointmentStatus(String id, String newStatus) async {
    final idx = state.appointments.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    final updatedItem = state.appointments[idx].copyWith(status: newStatus);
    final updatedList = [...state.appointments];
    updatedList[idx] = updatedItem;
    state = state.copyWith(appointments: updatedList);
    _persistAppointments(updatedList);

    if (_useRemoteApi && !id.startsWith('appt-')) {
      try {
        final client = ref.read(apiClientProvider);
        await client.patch<Map<String, dynamic>>(
          '/api/v1/patient/appointments/$id',
          data: {'status': newStatus},
        );
      } catch (_) {}
    }
  }

  Future<void> deleteAppointment(String id) async {
    final updatedList = state.appointments.where((a) => a.id != id).toList();
    state = state.copyWith(appointments: updatedList);
    _persistAppointments(updatedList);

    if (_useRemoteApi && !id.startsWith('appt-')) {
      try {
        final client = ref.read(apiClientProvider);
        await client.delete<dynamic>('/api/v1/patient/appointments/$id');
      } catch (_) {}
    }
  }

  // -------------------- Reminders CRUD --------------------

  Future<MedicineReminderModel?> addReminder({
    String? familyMemberId,
    required String medicineName,
    String? dosage,
    String scheduleTime = '08:00 AM',
    String frequency = 'daily',
    String mealTiming = 'after_food',
    String? notes,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final draft = MedicineReminderModel(
      id: 'rem-${DateTime.now().millisecondsSinceEpoch}',
      familyMemberId: familyMemberId,
      medicineName: medicineName.trim(),
      dosage: _nullIfBlank(dosage),
      scheduleTime: scheduleTime.trim().isEmpty ? '08:00 AM' : scheduleTime.trim(),
      frequency: frequency,
      mealTiming: mealTiming,
      notes: _nullIfBlank(notes),
      isActive: true,
      createdAt: DateTime.now(),
    );
    try {
      MedicineReminderModel saved = draft;
      if (_useRemoteApi) {
        final client = ref.read(apiClientProvider);
        final res = await client.post<Map<String, dynamic>>(
          '/api/v1/patient/reminders',
          data: draft.toApiJson(),
        );
        final payload = res.data;
        if (payload != null) {
          saved = MedicineReminderModel.fromJson(payload);
        }
      }
      final updated = [saved, ...state.reminders];
      _persistReminders(updated);
      state = state.copyWith(reminders: updated, isSaving: false);
      return saved;
    } catch (_) {
      state = state.copyWith(isSaving: false, error: 'Failed to save reminder.');
      return null;
    }
  }

  Future<void> toggleReminderActive(String id, bool isActive) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final updatedList = [...state.reminders];
    updatedList[idx] = updatedList[idx].copyWith(isActive: isActive);
    state = state.copyWith(reminders: updatedList);
    _persistReminders(updatedList);

    if (_useRemoteApi && !id.startsWith('rem-')) {
      try {
        final client = ref.read(apiClientProvider);
        await client.patch<Map<String, dynamic>>(
          '/api/v1/patient/reminders/$id',
          data: {'is_active': isActive},
        );
      } catch (_) {}
    }
  }

  Future<void> markReminderTaken(String id) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final now = DateTime.now();
    final updatedList = [...state.reminders];
    updatedList[idx] = updatedList[idx].copyWith(lastTakenAt: now);
    state = state.copyWith(reminders: updatedList);
    _persistReminders(updatedList);

    if (_useRemoteApi && !id.startsWith('rem-')) {
      try {
        final client = ref.read(apiClientProvider);
        await client.post<Map<String, dynamic>>(
          '/api/v1/patient/reminders/$id/mark-taken',
        );
      } catch (_) {}
    }
  }

  Future<void> deleteReminder(String id) async {
    final updatedList = state.reminders.where((r) => r.id != id).toList();
    state = state.copyWith(reminders: updatedList);
    _persistReminders(updatedList);

    if (_useRemoteApi && !id.startsWith('rem-')) {
      try {
        final client = ref.read(apiClientProvider);
        await client.delete<dynamic>('/api/v1/patient/reminders/$id');
      } catch (_) {}
    }
  }
}

final appointmentsRemindersProvider =
    NotifierProvider<AppointmentsRemindersNotifier, AppointmentsRemindersState>(
  AppointmentsRemindersNotifier.new,
);
