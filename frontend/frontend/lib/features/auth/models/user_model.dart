import '../utils/role_utils.dart';

class UserModel {
  final int id;
  final String username;
  final String fullName;
  final String? displayName;
  final String? email;
  final bool emailVerified;
  final bool twoFactorEnabled;
  final String? avatarUrl;
  final String? provider;
  final String role; // MANAGER, STAFF (legacy: Admin, Pharmacist, Staff)
  final String status; // ACTIVE, INACTIVE
  final DateTime? joinedAt;

  const UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    this.displayName,
    this.email,
    this.emailVerified = false,
    this.twoFactorEnabled = false,
    this.avatarUrl,
    this.provider,
    required this.role,
    this.status = 'ACTIVE',
    this.joinedAt,
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get isManager => isManagerRole(role);
  bool get isOAuth =>
      provider != null &&
      provider!.isNotEmpty &&
      provider!.toUpperCase() != 'INTERNAL';

  String get effectiveName {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    if (fullName.trim().isNotEmpty) return fullName.trim();
    return username;
  }

  String get initials {
    final parts = effectiveName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'U';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  UserModel copyWith({
    int? id,
    String? username,
    String? fullName,
    String? displayName,
    String? email,
    bool? emailVerified,
    bool? twoFactorEnabled,
    String? avatarUrl,
    String? provider,
    String? role,
    String? status,
    DateTime? joinedAt,
  }) {
    final nextDisplay = displayName ?? this.displayName;
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? nextDisplay ?? this.fullName,
      displayName: nextDisplay,
      email: email ?? this.email,
      emailVerified: emailVerified ?? this.emailVerified,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      provider: provider ?? this.provider,
      role: role ?? this.role,
      status: status ?? this.status,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final username = json['username'] as String? ?? 'user';
    final display = json['display_name'] as String? ??
        json['displayName'] as String?;
    final fullName = (display != null && display.trim().isNotEmpty)
        ? display.trim()
        : (json['fullName'] as String? ?? username);
    final statusRaw = json['status'] as String?;
    final isActiveLegacy = json['isActive'] as bool?;
    final status = statusRaw ??
        (isActiveLegacy == false ? 'INACTIVE' : 'ACTIVE');

    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      username: username,
      fullName: fullName,
      displayName: display,
      email: json['email'] as String?,
      emailVerified: json['email_verified'] as bool? ??
          json['emailVerified'] as bool? ??
          false,
      twoFactorEnabled: json['two_factor_enabled'] as bool? ??
          json['twoFactorEnabled'] as bool? ??
          false,
      avatarUrl: json['avatar_url'] as String? ?? json['avatarUrl'] as String?,
      provider: json['provider'] as String?,
      role: json['role'] as String? ?? 'STAFF',
      status: status,
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'].toString())
          : (json['joinedAt'] != null
              ? DateTime.tryParse(json['joinedAt'].toString())
              : null),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'fullName': fullName,
        'display_name': displayName,
        'email': email,
        'email_verified': emailVerified,
        'two_factor_enabled': twoFactorEnabled,
        'avatar_url': avatarUrl,
        'provider': provider,
        'role': role,
        'status': status,
        'isActive': isActive,
        if (joinedAt != null) 'joined_at': joinedAt!.toIso8601String(),
      };
}
