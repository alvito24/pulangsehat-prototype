class ActivityLog {
  final String id;
  final String message;
  final DateTime timestamp;
  final ActivityType type;

  ActivityLog({
    required this.id,
    required this.message,
    required this.timestamp,
    required this.type,
  });

  String get formattedTime {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

enum ActivityType { medication, alert, info }
