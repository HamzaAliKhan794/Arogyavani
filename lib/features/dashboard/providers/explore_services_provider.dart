import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/local_storage_bridge.dart';

@immutable
class SavedDoctor {
  final String id;
  final String name;
  final String specialty;
  final String hospital;
  final String phone;

  const SavedDoctor({
    required this.id,
    required this.name,
    required this.specialty,
    this.hospital = '',
    this.phone = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'specialty': specialty,
        'hospital': hospital,
        'phone': phone,
      };

  factory SavedDoctor.fromJson(Map<String, dynamic> m) => SavedDoctor(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        specialty: m['specialty']?.toString() ?? 'General Medicine',
        hospital: m['hospital']?.toString() ?? '',
        phone: m['phone']?.toString() ?? '',
      );
}

@immutable
class SavedHospital {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String mapUrl;

  const SavedHospital({
    required this.id,
    required this.name,
    this.address = '',
    this.phone = '',
    this.mapUrl = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'phone': phone,
        'mapUrl': mapUrl,
      };

  factory SavedHospital.fromJson(Map<String, dynamic> m) => SavedHospital(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        address: m['address']?.toString() ?? '',
        phone: m['phone']?.toString() ?? '',
        mapUrl: m['mapUrl']?.toString() ?? '',
      );
}

@immutable
class ChatMessage {
  final bool isUser;
  final String text;

  const ChatMessage({required this.isUser, required this.text});
}

@immutable
class ExploreServicesState {
  final List<SavedDoctor> savedDoctors;
  final List<SavedHospital> savedHospitals;
  final List<ChatMessage> chatMessages;

  const ExploreServicesState({
    this.savedDoctors = const [],
    this.savedHospitals = const [],
    this.chatMessages = const [],
  });

  ExploreServicesState copyWith({
    List<SavedDoctor>? savedDoctors,
    List<SavedHospital>? savedHospitals,
    List<ChatMessage>? chatMessages,
  }) {
    return ExploreServicesState(
      savedDoctors: savedDoctors ?? this.savedDoctors,
      savedHospitals: savedHospitals ?? this.savedHospitals,
      chatMessages: chatMessages ?? this.chatMessages,
    );
  }
}

class ExploreServicesNotifier extends Notifier<ExploreServicesState> {
  @override
  ExploreServicesState build() {
    List<SavedDoctor> doctors = const [];
    List<SavedHospital> hospitals = const [];

    final rawDocs = LocalStorageBridge.load('saved_doctors');
    if (rawDocs != null) {
      try {
        doctors = (jsonDecode(rawDocs) as List<dynamic>)
            .map((e) => SavedDoctor.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final rawHosps = LocalStorageBridge.load('saved_hospitals');
    if (rawHosps != null) {
      try {
        hospitals = (jsonDecode(rawHosps) as List<dynamic>)
            .map((e) => SavedHospital.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    return ExploreServicesState(
      savedDoctors: doctors,
      savedHospitals: hospitals,
    );
  }

  void addDoctor({
    required String name,
    required String specialty,
    String hospital = '',
    String phone = '',
  }) {
    final doc = SavedDoctor(
      id: 'doc-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      specialty: specialty.trim().isEmpty ? 'General Medicine' : specialty.trim(),
      hospital: hospital.trim(),
      phone: phone.trim(),
    );
    final updated = [doc, ...state.savedDoctors];
    state = state.copyWith(savedDoctors: updated);
    LocalStorageBridge.save('saved_doctors', jsonEncode(updated.map((d) => d.toJson()).toList()));
  }

  void removeDoctor(String id) {
    final updated = state.savedDoctors.where((d) => d.id != id).toList();
    state = state.copyWith(savedDoctors: updated);
    LocalStorageBridge.save('saved_doctors', jsonEncode(updated.map((d) => d.toJson()).toList()));
  }

  void addHospital({
    required String name,
    String address = '',
    String phone = '',
    String mapUrl = '',
  }) {
    final cleanName = name.trim();
    if (state.savedHospitals.any((h) => h.name.toLowerCase() == cleanName.toLowerCase())) {
      return;
    }
    final hosp = SavedHospital(
      id: 'hosp-${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      address: address.trim(),
      phone: phone.trim(),
      mapUrl: mapUrl.trim(),
    );
    final updated = [hosp, ...state.savedHospitals];
    state = state.copyWith(savedHospitals: updated);
    LocalStorageBridge.save('saved_hospitals', jsonEncode(updated.map((h) => h.toJson()).toList()));
  }

  void removeHospital(String id) {
    final updated = state.savedHospitals.where((h) => h.id != id).toList();
    state = state.copyWith(savedHospitals: updated);
    LocalStorageBridge.save('saved_hospitals', jsonEncode(updated.map((h) => h.toJson()).toList()));
  }

  void addChatMessage({required bool isUser, required String text}) {
    state = state.copyWith(
      chatMessages: [...state.chatMessages, ChatMessage(isUser: isUser, text: text)],
    );
  }

  void clearChat() {
    state = state.copyWith(chatMessages: const []);
  }
}

final exploreServicesProvider =
    NotifierProvider<ExploreServicesNotifier, ExploreServicesState>(
  ExploreServicesNotifier.new,
);
