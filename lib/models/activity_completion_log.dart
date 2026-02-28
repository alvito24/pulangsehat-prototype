 class ActivityCompletionLog {
  final String id;
  final String taskId;
  final String userId;
  final DateTime completedAt;
  final int? actualValue;
  final String? actualUnit;
  final String? notes;
  final bool skipped;

  ActivityCompletionLog({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.completedAt,
    this.actualValue,
    this.actualUnit,
    this.notes,
    required this.skipped,
  });

  factory ActivityCompletionLog.fromJson(Map<String, dynamic> json) {
    return ActivityCompletionLog(
      id: json['id'] as String,
      taskId: json['taskId'] as String,
      userId: json['userId'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      actualValue: json['actualValue'] as int?,
      actualUnit: json['actualUnit'] as String?,
      notes: json['notes'] as String?,
      skipped: json['skipped'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'taskId': taskId,
      'userId': userId,
      'completedAt': completedAt.toIso8601String(),
      'actualValue': actualValue,
      'actualUnit': actualUnit,
      'notes': notes,
      'skipped': skipped,
    };
  }

  bool get isCompleted => !skipped;
  String get status => skipped ? 'skipped' : 'completed';
}
