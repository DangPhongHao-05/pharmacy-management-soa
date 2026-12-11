enum NotificationSeverity { danger, warning, info }

class NotificationItemModel {
  final String id;
  final String title;
  final String message;
  final NotificationSeverity severity;
  final DateTime timestamp;
  final bool isRead;

  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.message,
    required this.severity,
    required this.timestamp,
    this.isRead = false,
  });

  NotificationItemModel copyWith({bool? isRead}) {
    return NotificationItemModel(
      id: id,
      title: title,
      message: message,
      severity: severity,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}
