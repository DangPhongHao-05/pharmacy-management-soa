class UserSessionModel {
  final String sessionId;
  final String deviceName;
  final String ipAddress;
  final String? userAgent;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;
  final DateTime? expiresAt;
  final bool isCurrent;

  const UserSessionModel({
    required this.sessionId,
    required this.deviceName,
    required this.ipAddress,
    this.userAgent,
    this.createdAt,
    this.lastActiveAt,
    this.expiresAt,
    this.isCurrent = false,
  });

  factory UserSessionModel.fromJson(Map<String, dynamic> json) {
    return UserSessionModel(
      sessionId: json['session_id'] as String? ?? '',
      deviceName:
          json['device_name'] as String? ?? 'Thiết bị không xác định',
      ipAddress: json['ip_address'] as String? ?? 'Không xác định',
      userAgent: json['user_agent'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.tryParse(json['last_active_at'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      isCurrent: json['current'] as bool? ?? false,
    );
  }
}
