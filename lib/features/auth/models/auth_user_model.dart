/// Represents an authenticated user identity from Supabase Auth.
class AuthUserModel {
  final String id;
  final String? phone;
  final String? role;
  final String? email;
  final DateTime? createdAt;
  final bool isShowcase;

  const AuthUserModel({
    required this.id,
    this.phone,
    this.role,
    this.email,
    this.createdAt,
    this.isShowcase = false,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return AuthUserModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString(),
      email: json['email']?.toString(),
      createdAt: parseDate(json['created_at']),
      isShowcase: json['is_showcase'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'role': role,
      'email': email,
      'created_at': createdAt?.toIso8601String(),
      'is_showcase': isShowcase,
    };
  }

  @override
  String toString() => 'AuthUserModel(id: $id, role: $role)';
}
