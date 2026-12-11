class UserModel {
  final int id;
  final String username;
  final String fullName;
  final String role; // Admin, Pharmacist, Staff
  final bool isActive;

  const UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.isActive = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      username: json['username'] as String? ?? 'user',
      fullName: json['fullName'] as String? ??
          json['username'] as String? ??
          'Dược sĩ',
      role: json['role'] as String? ?? 'Pharmacist',
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'fullName': fullName,
        'role': role,
        'isActive': isActive,
      };
}
