import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../auth/models/auth_state.dart';
import '../../auth/providers/auth_provider.dart';

/// Event returned by `GET /api/v1/patient/timeline`.
@immutable
class CloudTimelineEvent {
  final String id;
  final String eventType; // opd_visit | appointment | ai_summary | lab_report | prescription | document
  final DateTime timestamp;
  final String title;
  final String subtitle;
  final String badge;
  final String status;
  final bool isFlagged;
  final String? familyMemberId;
  final Map<String, dynamic> metadata;

  const CloudTimelineEvent({
    required this.id,
    required this.eventType,
    required this.timestamp,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.status,
    this.isFlagged = false,
    this.familyMemberId,
    this.metadata = const {},
  });

  String? get recordId {
    final v = metadata['record_id'];
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  factory CloudTimelineEvent.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['metadata'];
    return CloudTimelineEvent(
      id: (json['id'] ?? '').toString(),
      eventType: (json['event_type'] ?? 'document').toString(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      badge: (json['badge'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      isFlagged: json['is_flagged'] == true,
      familyMemberId: _nullIfBlank(json['family_member_id']),
      metadata: rawMeta is Map<String, dynamic> ? rawMeta : const {},
    );
  }

  static String? _nullIfBlank(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}

@immutable
class UnifiedTimelineState {
  final List<CloudTimelineEvent> events;
  final bool isLoading;
  final bool hasLoaded;
  final String? error;
  final DateTime? lastSyncedAt;

  const UnifiedTimelineState({
    this.events = const [],
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
    this.lastSyncedAt,
  });

  UnifiedTimelineState copyWith({
    List<CloudTimelineEvent>? events,
    bool? isLoading,
    bool? hasLoaded,
    String? error,
    bool clearError = false,
    DateTime? lastSyncedAt,
  }) {
    return UnifiedTimelineState(
      events: events ?? this.events,
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      error: clearError ? null : (error ?? this.error),
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class UnifiedTimelineNotifier extends Notifier<UnifiedTimelineState> {
  bool get _useRemoteApi {
    final auth = ref.read(authProvider);
    return !ApiConfig.isMockAuthEnabled && auth.isAuthenticated;
  }

  @override
  UnifiedTimelineState build() {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!ApiConfig.isMockAuthEnabled && next.isAuthenticated && !(prev?.isAuthenticated ?? false)) {
        loadTimeline();
      } else if (!next.isAuthenticated && (prev?.isAuthenticated ?? false)) {
        state = const UnifiedTimelineState();
      }
    });

    if (!ApiConfig.isMockAuthEnabled && ref.read(authProvider).isAuthenticated) {
      Future.microtask(loadTimeline);
    }

    return const UnifiedTimelineState();
  }

  Future<void> loadTimeline({String? category}) async {
    if (!_useRemoteApi) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final client = ref.read(apiClientProvider);
      final queryParams = <String, dynamic>{};
      if (category != null && category.trim().isNotEmpty && category != 'all') {
        queryParams['category'] = category.trim();
      }
      final res = await client.get<Map<String, dynamic>>(
        '/api/v1/patient/timeline',
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = res.data ?? const <String, dynamic>{};
      final items = (data['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(CloudTimelineEvent.fromJson)
          .toList();
      state = state.copyWith(
        events: items,
        isLoading: false,
        hasLoaded: true,
        lastSyncedAt: DateTime.now(),
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: 'Could not load cloud timeline. Showing saved records.',
      );
    }
  }
}

final unifiedTimelineProvider = NotifierProvider<UnifiedTimelineNotifier, UnifiedTimelineState>(
  UnifiedTimelineNotifier.new,
);
