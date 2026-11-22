import 'package:flutter/foundation.dart';
import 'user_profile_model.dart';

/// Typed model matching the FastAPI `PatientProfileResponse` schema.
@immutable
class PatientProfileModel {
  final String id;
  final String userId;
  final String? phoneNumber;
  final String role;
  final bool isActive;
  final String fullName;
  final DateTime dateOfBirth;
  final String gender;
  final String? bloodGroup;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? addressCity;
  final String? addressState;
  final String? addressPincode;
  final String? abhaAddress;
  final String? abhaNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PatientProfileModel({
    required this.id,
    required this.userId,
    this.phoneNumber,
    this.role = 'patient',
    this.isActive = true,
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    this.bloodGroup,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.addressCity,
    this.addressState,
    this.addressPincode,
    this.abhaAddress,
    this.abhaNumber,
    this.createdAt,
    this.updatedAt,
  });

  factory PatientProfileModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDob;
    if (json['date_of_birth'] != null) {
      try {
        parsedDob = DateTime.parse(json['date_of_birth'].toString());
      } catch (_) {
        parsedDob = DateTime(2000, 1, 1);
      }
    } else {
      parsedDob = DateTime(2000, 1, 1);
    }

    DateTime? parsedCreatedAt;
    if (json['created_at'] != null) {
      try {
        parsedCreatedAt = DateTime.parse(json['created_at'].toString());
      } catch (_) {}
    }

    DateTime? parsedUpdatedAt;
    if (json['updated_at'] != null) {
      try {
        parsedUpdatedAt = DateTime.parse(json['updated_at'].toString());
      } catch (_) {}
    }

    return PatientProfileModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString(),
      role: json['role']?.toString() ?? 'patient',
      isActive: json['is_active'] == true,
      fullName: json['full_name']?.toString() ?? '',
      dateOfBirth: parsedDob,
      gender: json['gender']?.toString() ?? 'other',
      bloodGroup: json['blood_group']?.toString(),
      emergencyContactName: json['emergency_contact_name']?.toString(),
      emergencyContactPhone: json['emergency_contact_phone']?.toString(),
      addressCity: json['address_city']?.toString(),
      addressState: json['address_state']?.toString(),
      addressPincode: json['address_pincode']?.toString(),
      abhaAddress: json['abha_address']?.toString(),
      abhaNumber: json['abha_number']?.toString(),
      createdAt: parsedCreatedAt,
      updatedAt: parsedUpdatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      'role': role,
      'is_active': isActive,
      'full_name': fullName,
      'date_of_birth':
          '${dateOfBirth.year.toString().padLeft(4, '0')}-${dateOfBirth.month.toString().padLeft(2, '0')}-${dateOfBirth.day.toString().padLeft(2, '0')}',
      'gender': gender,
      if (bloodGroup != null) 'blood_group': bloodGroup,
      if (emergencyContactName != null) 'emergency_contact_name': emergencyContactName,
      if (emergencyContactPhone != null) 'emergency_contact_phone': emergencyContactPhone,
      if (addressCity != null) 'address_city': addressCity,
      if (addressState != null) 'address_state': addressState,
      if (addressPincode != null) 'address_pincode': addressPincode,
      if (abhaAddress != null) 'abha_address': abhaAddress,
      if (abhaNumber != null) 'abha_number': abhaNumber,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  /// Converts this backend model into the existing UI-facing [PatientProfile] entity.
  PatientProfile toPatientProfile({
    List<String> knownAllergies = const [],
    List<String> chronicConditions = const [],
    double heightCm = 175.0,
    double weightKg = 68.0,
  }) {
    final addressParts = [addressCity, addressState, addressPincode]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(', ');

    return PatientProfile(
      id: id,
      fullName: fullName,
      mobileNumber: phoneNumber ?? '',
      email: '',
      gender: gender.isNotEmpty ? '${gender[0].toUpperCase()}${gender.substring(1)}' : 'Other',
      dateOfBirth: dateOfBirth,
      bloodGroup: bloodGroup ?? 'O+',
      abhaId: abhaNumber ?? (abhaAddress ?? 'Not linked'),
      abhaAddress: abhaAddress ?? '',
      emergencyContactName: emergencyContactName ?? 'None specified',
      emergencyContactPhone: emergencyContactPhone ?? '',
      address: addressParts.isNotEmpty ? addressParts : 'Not provided',
      knownAllergies: knownAllergies,
      chronicConditions: chronicConditions,
      heightCm: heightCm,
      weightKg: weightKg,
    );
  }
}
