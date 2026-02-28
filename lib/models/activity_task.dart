class ActivityTask {
  final String id;
  final String userId;
  final String? articleId;
  final String title;
  final String? description;
  final String activityType;
  final String frequency;
  final List<String> scheduledDays;
  final String? scheduledTime;
  final int? targetValue;
  final String? targetUnit;
  final bool reminderEnabled;
  final int? reminderMinutesBefore;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? completionCount;
  final bool? completedToday;
  final DateTime createdAt;
  final DateTime updatedAt;

  ActivityTask({
    required this.id,
    required this.userId,
    this.articleId,
    required this.title,
    this.description,
    required this.activityType,
    required this.frequency,
    required this.scheduledDays,
    this.scheduledTime,
    this.targetValue,
    this.targetUnit,
    required this.reminderEnabled,
    this.reminderMinutesBefore,
    required this.isActive,
    this.startDate,
    this.endDate,
    this.completionCount,
    this.completedToday,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ActivityTask.fromJson(Map<String, dynamic> json) {
    return ActivityTask(
      id: json['id'] as String,
      userId: json['userId'] as String,
      articleId: json['articleId'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      activityType: json['activityType'] as String,
      frequency: json['frequency'] as String,
      scheduledDays: (json['scheduledDays'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      scheduledTime: json['scheduledTime'] as String?,
      targetValue: json['targetValue'] as int?,
      targetUnit: json['targetUnit'] as String?,
      reminderEnabled: json['reminderEnabled'] as bool,
      reminderMinutesBefore: json['reminderMinutesBefore'] as int?,
      isActive: json['isActive'] as bool,
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'] as String)
          : null,
      endDate: json['endDate'] != null
          ? DateTime.parse(json['endDate'] as String)
          : null,
      completionCount: json['completionCount'] as int?,
      completedToday: json['completedToday'] as bool?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'articleId': articleId,
      'title': title,
      'description': description,
      'activityType': activityType,
      'frequency': frequency,
      'scheduledDays': scheduledDays,
      'scheduledTime': scheduledTime,
      'targetValue': targetValue,
      'targetUnit': targetUnit,
      'reminderEnabled': reminderEnabled,
      'reminderMinutesBefore': reminderMinutesBefore,
      'isActive': isActive,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  bool get isScheduledToday {
    final today = DateTime.now().weekday;
    final dayNames = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY'
    ];
    return scheduledDays.contains(dayNames[today - 1]);
  }
}
