import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/utils/local_storage_bridge.dart';
import '../../auth/models/auth_state.dart';
import '../../auth/providers/auth_provider.dart';

const List<String> kFamilyRelationships = [
  'mother',
  'father',
  'spouse',
  'child',
  'sibling',
  'grandparent',
  'other',
];

const List<String> kBloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

const List<String> kFamilyGenders = [
  'female',
  'male',
  'other',
  'undisclosed',
];

@immutable
class FamilyMember {
  final String id;
  final String fullName;
  final String relationshipType;
  final int? age;
  final String gender;
  final String? bloodGroup;
  final String? allergies;
  final String? chronicConditions;
  final String? abhaNumber;
  final bool isActive;
  final DateTime createdAt;

  const FamilyMember({
    required this.id,
    required this.fullName,
    this.relationshipType = 'other',
    this.age,
    this.gender = 'other',
    this.bloodGroup,
    this.allergies,
    this.chronicConditions,
    this.abhaNumber,
    this.isActive = true,
    required this.createdAt,
  });

  String get relationshipLabel {
    switch (relationshipType) {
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
        return tr('Family Member');
    }
  }

  String get genderLabel {
    switch (gender) {
      case 'male':
        return tr('Male');
      case 'female':
        return tr('Female');
      case 'undisclosed':
        return tr('Undisclosed');
      default:
        return tr('Other');
    }
  }

  String get shortSummary {
    final parts = <String>[];
    if (age != null) parts.add('$age ${tr('yrs')}');
    if (gender != 'other' && gender != 'undisclosed') parts.add(genderLabel);
    if (bloodGroup != null && bloodGroup!.isNotEmpty) parts.add(bloodGroup!);
    return parts.isEmpty ? relationshipLabel : parts.join(' · ');
  }

  IconData get icon {
    switch (relationshipType) {
      case 'mother':
      case 'grandparent':
        return Icons.elderly_woman_rounded;
      case 'father':
        return Icons.elderly_rounded;
      case 'child':
        return Icons.child_care_rounded;
      case 'spouse':
        return Icons.favorite_outline_rounded;
      default:
        return Icons.person_outline_rounded;
    }
  }

  Color get accentColor {
    switch (relationshipType) {
      case 'mother':
        return const Color(0xFFDB2777);
      case 'father':
        return const Color(0xFF2563EB);
      case 'child':
        return const Color(0xFF0D9488);
      case 'spouse':
        return const Color(0xFF7C3AED);
      case 'grandparent':
        return const Color(0xFFD97706);
      default:
        return AppColors.medicalBlue;
    }
  }

  String get initial => fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'F';

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['fullName'] ?? '').toString(),
      relationshipType: (json['relationship_type'] ?? json['relationshipType'] ?? 'other').toString(),
      age: json['age'] is int
          ? json['age'] as int
          : int.tryParse((json['age'] ?? '').toString()),
      gender: (json['gender'] ?? 'other').toString(),
      bloodGroup: _nullableString(json['blood_group'] ?? json['bloodGroup']),
      allergies: _nullableString(json['allergies']),
      chronicConditions: _nullableString(json['chronic_conditions'] ?? json['chronicConditions']),
      abhaNumber: _nullableString(json['abha_number'] ?? json['abhaNumber']),
      isActive: json['is_active'] is bool ? json['is_active'] as bool : (json['isActive'] is bool ? json['isActive'] as bool : true),
      createdAt: DateTime.tryParse((json['created_at'] ?? json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'full_name': fullName.trim(),
      'relationship_type': relationshipType,
      if (age != null) 'age': age,
      'gender': gender,
      'blood_group': (bloodGroup != null && bloodGroup!.trim().isNotEmpty) ? bloodGroup!.trim() : null,
      'allergies': _nullableString(allergies),
      'chronic_conditions': _nullableString(chronicConditions),
      'abha_number': _nullableString(abhaNumber),
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      'full_name': fullName,
      'relationship_type': relationshipType,
      'age': age,
      'gender': gender,
      'blood_group': bloodGroup,
      'allergies': allergies,
      'chronic_conditions': chronicConditions,
      'abha_number': abhaNumber,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static String? _nullableString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}

@immutable
class FamilyProfilesState {
  final List<FamilyMember> members;
  final String? activeMemberId; // null == Self (Primary Account)
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final bool hasLoadedFromApi;

  const FamilyProfilesState({
    this.members = const [],
    this.activeMemberId,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.hasLoadedFromApi = false,
  });

  FamilyMember? get activeMember {
    if (activeMemberId == null) return null;
    for (final m in members) {
      if (m.id == activeMemberId) return m;
    }
    return null;
  }

  FamilyProfilesState copyWith({
    List<FamilyMember>? members,
    String? activeMemberId,
    bool clearActiveMember = false,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearError = false,
    bool? hasLoadedFromApi,
  }) {
    return FamilyProfilesState(
      members: members ?? this.members,
      activeMemberId: clearActiveMember ? null : (activeMemberId ?? this.activeMemberId),
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
      hasLoadedFromApi: hasLoadedFromApi ?? this.hasLoadedFromApi,
    );
  }
}

class FamilyProfilesNotifier extends Notifier<FamilyProfilesState> {
  static const _storageKey = 'family_members';
  static const _activeKey = 'active_family_member_id';

  bool get _useRemoteApi {
    final auth = ref.read(authProvider);
    return !ApiConfig.isMockAuthEnabled && auth.isAuthenticated;
  }

  @override
  FamilyProfilesState build() {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!ApiConfig.isMockAuthEnabled && next.isAuthenticated && !(prev?.isAuthenticated ?? false)) {
        loadMembers();
      } else if (!next.isAuthenticated && (prev?.isAuthenticated ?? false)) {
        state = state.copyWith(clearActiveMember: true, hasLoadedFromApi: false);
        LocalStorageBridge.save(_activeKey, '');
      }
    });

    final restored = _restoreLocal();
    final activeId = LocalStorageBridge.load(_activeKey);
    final validActive = (activeId != null && restored.any((m) => m.id == activeId)) ? activeId : null;

    if (!ApiConfig.isMockAuthEnabled && ref.read(authProvider).isAuthenticated) {
      Future.microtask(loadMembers);
    }

    return FamilyProfilesState(
      members: restored,
      activeMemberId: validActive,
    );
  }

  List<FamilyMember> _restoreLocal() {
    final raw = LocalStorageBridge.load(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FamilyMember.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void _persistLocal(List<FamilyMember> members, String? activeId) {
    try {
      LocalStorageBridge.save(_storageKey, jsonEncode(members.map((m) => m.toLocalJson()).toList()));
      LocalStorageBridge.save(_activeKey, activeId ?? '');
    } catch (_) {}
  }

  Future<void> loadMembers() async {
    if (!_useRemoteApi) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.get<Map<String, dynamic>>('/api/v1/patient/family-members');
      final data = res.data ?? const <String, dynamic>{};
      final items = (data['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(FamilyMember.fromJson)
          .toList();
      final keepActive = state.activeMemberId != null && items.any((m) => m.id == state.activeMemberId)
          ? state.activeMemberId
          : null;
      _persistLocal(items, keepActive);
      state = state.copyWith(
        members: items,
        activeMemberId: keepActive,
        clearActiveMember: keepActive == null,
        isLoading: false,
        hasLoadedFromApi: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasLoadedFromApi: true,
        error: 'Could not sync family profiles. Showing saved copy.',
      );
    }
  }

  void selectActiveMember(String? memberId) {
    if (memberId == null) {
      state = state.copyWith(clearActiveMember: true);
      _persistLocal(state.members, null);
    } else if (state.members.any((m) => m.id == memberId)) {
      state = state.copyWith(activeMemberId: memberId);
      _persistLocal(state.members, memberId);
    }
  }

  Future<FamilyMember?> addMember({
    required String fullName,
    required String relationshipType,
    int? age,
    required String gender,
    String? bloodGroup,
    String? allergies,
    String? chronicConditions,
    String? abhaNumber,
    bool switchToNew = false,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final draft = FamilyMember(
      id: 'fam-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      relationshipType: relationshipType,
      age: age,
      gender: gender,
      bloodGroup: (bloodGroup != null && bloodGroup.trim().isNotEmpty) ? bloodGroup.trim() : null,
      allergies: (allergies != null && allergies.trim().isNotEmpty) ? allergies.trim() : null,
      chronicConditions: (chronicConditions != null && chronicConditions.trim().isNotEmpty)
          ? chronicConditions.trim()
          : null,
      abhaNumber: (abhaNumber != null && abhaNumber.trim().isNotEmpty) ? abhaNumber.trim() : null,
      createdAt: DateTime.now(),
    );

    try {
      FamilyMember saved = draft;
      if (_useRemoteApi) {
        final client = ref.read(apiClientProvider);
        final res = await client.post<Map<String, dynamic>>(
          '/api/v1/patient/family-members',
          data: draft.toApiJson(),
        );
        final payload = res.data;
        if (payload != null) {
          saved = FamilyMember.fromJson(payload);
        }
      }
      final updated = [...state.members, saved];
      final nextActive = switchToNew ? saved.id : state.activeMemberId;
      _persistLocal(updated, nextActive);
      state = state.copyWith(
        members: updated,
        activeMemberId: nextActive,
        clearActiveMember: nextActive == null,
        isSaving: false,
      );
      return saved;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'Failed to save family member. Please try again.');
      return null;
    }
  }

  Future<FamilyMember?> updateMember(
    String memberId, {
    required String fullName,
    required String relationshipType,
    int? age,
    required String gender,
    String? bloodGroup,
    String? allergies,
    String? chronicConditions,
    String? abhaNumber,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final existingIdx = state.members.indexWhere((m) => m.id == memberId);
    if (existingIdx == -1) {
      state = state.copyWith(isSaving: false);
      return null;
    }
    final existing = state.members[existingIdx];
    final draft = FamilyMember(
      id: existing.id,
      fullName: fullName.trim(),
      relationshipType: relationshipType,
      age: age,
      gender: gender,
      bloodGroup: (bloodGroup != null && bloodGroup.trim().isNotEmpty) ? bloodGroup.trim() : null,
      allergies: (allergies != null && allergies.trim().isNotEmpty) ? allergies.trim() : null,
      chronicConditions: (chronicConditions != null && chronicConditions.trim().isNotEmpty)
          ? chronicConditions.trim()
          : null,
      abhaNumber: (abhaNumber != null && abhaNumber.trim().isNotEmpty) ? abhaNumber.trim() : null,
      isActive: existing.isActive,
      createdAt: existing.createdAt,
    );

    try {
      FamilyMember saved = draft;
      if (_useRemoteApi && !memberId.startsWith('fam-')) {
        final client = ref.read(apiClientProvider);
        final res = await client.patch<Map<String, dynamic>>(
          '/api/v1/patient/family-members/$memberId',
          data: draft.toApiJson(),
        );
        final payload = res.data;
        if (payload != null) {
          saved = FamilyMember.fromJson(payload);
        }
      }
      final updated = [...state.members];
      updated[existingIdx] = saved;
      _persistLocal(updated, state.activeMemberId);
      state = state.copyWith(members: updated, isSaving: false);
      return saved;
    } catch (_) {
      state = state.copyWith(isSaving: false, error: 'Failed to update family member.');
      return null;
    }
  }

  Future<bool> deleteMember(String memberId) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      if (_useRemoteApi && !memberId.startsWith('fam-')) {
        final client = ref.read(apiClientProvider);
        await client.delete<dynamic>('/api/v1/patient/family-members/$memberId');
      }
      final updated = state.members.where((m) => m.id != memberId).toList();
      final nextActive = state.activeMemberId == memberId ? null : state.activeMemberId;
      _persistLocal(updated, nextActive);
      state = state.copyWith(
        members: updated,
        activeMemberId: nextActive,
        clearActiveMember: nextActive == null,
        isSaving: false,
      );
      return true;
    } catch (_) {
      state = state.copyWith(isSaving: false, error: 'Could not delete family member.');
      return false;
    }
  }
}

final familyProfilesProvider = NotifierProvider<FamilyProfilesNotifier, FamilyProfilesState>(
  FamilyProfilesNotifier.new,
);
