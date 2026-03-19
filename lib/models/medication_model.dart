class TimeWindowRecommendation {
  final String timeWindowStart;
  final String timeWindowEnd;
  final String timingRelation;

  TimeWindowRecommendation({
    required this.timeWindowStart,
    required this.timeWindowEnd,
    required this.timingRelation,
  });

  factory TimeWindowRecommendation.fromJson(Map<String, dynamic> json) {
    return TimeWindowRecommendation(
      timeWindowStart: json['timeWindowStart'] ?? '',
      timeWindowEnd: json['timeWindowEnd'] ?? '',
      timingRelation: json['timingRelation'] ?? 'after_meal',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timeWindowStart': timeWindowStart,
      'timeWindowEnd': timeWindowEnd,
      'timingRelation': timingRelation,
    };
  }
}

class ScanMedicationItem {
  final String name;
  final String dosage;
  final String? frequency;
  final String? timing;
  final String? instructions;
  final double confidence;
  final List<TimeWindowRecommendation>? recommendedTimeWindows;
  final String? recommendedStartDate;
  final String? recommendedEndDate;
  final int? recommendedReminderInterval;

  ScanMedicationItem({
    required this.name,
    required this.dosage,
    this.frequency,
    this.timing,
    this.instructions,
    required this.confidence,
    this.recommendedTimeWindows,
    this.recommendedStartDate,
    this.recommendedEndDate,
    this.recommendedReminderInterval,
  });

  factory ScanMedicationItem.fromJson(Map<String, dynamic> json) {
    return ScanMedicationItem(
      name: json['name'] ?? '',
      dosage: json['dosage'] ?? '',
      frequency: json['frequency'],
      timing: json['timing'],
      instructions: json['instructions'],
      confidence: (json['confidence'] ?? 0).toDouble(),
      recommendedTimeWindows: (json['recommendedTimeWindows'] as List<dynamic>?)
          ?.map((e) => TimeWindowRecommendation.fromJson(e))
          .toList(),
      recommendedStartDate: json['recommendedStartDate'],
      recommendedEndDate: json['recommendedEndDate'],
      recommendedReminderInterval: json['recommendedReminderInterval'],
    );
  }
}

class ScanResponseModel {
  final List<ScanMedicationItem> medications;
  final String rawText;
  final String imageUrl;
  final String patientProfileId;

  ScanResponseModel({
    required this.medications,
    required this.rawText,
    required this.imageUrl,
    required this.patientProfileId,
  });

  factory ScanResponseModel.fromJson(Map<String, dynamic> json) {
    return ScanResponseModel(
      medications: (json['medications'] as List<dynamic>?)
              ?.map((e) => ScanMedicationItem.fromJson(e))
              .toList() ??
          [],
      rawText: json['rawText'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      patientProfileId: json['patientProfileId'] ?? '',
    );
  }
}

class ScheduleModel {
  final String id;
  final String medicationId;
  final String timeOfDay;
  final String timeWindowStart;
  final String timeWindowEnd;
  final String timingRelation;
  final String frequency;
  final String? reminderTime;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  ScheduleModel({
    required this.id,
    required this.medicationId,
    required this.timeOfDay,
    this.timeWindowStart = '',
    this.timeWindowEnd = '',
    required this.timingRelation,
    required this.frequency,
    this.reminderTime,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    return ScheduleModel(
      id: json['id'] ?? '',
      medicationId: json['medicationId'] ?? '',
      timeOfDay: json['timeOfDay'] ?? '',
      timeWindowStart: json['timeWindowStart'] ?? json['timeOfDay'] ?? '',
      timeWindowEnd: json['timeWindowEnd'] ?? '',
      timingRelation: json['timingRelation'] ?? '',
      frequency: json['frequency'] ?? '',
      reminderTime: json['reminderTime'],
      isActive: json['isActive'] ?? false,
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicationId': medicationId,
      'timeOfDay': timeOfDay,
      'timeWindowStart': timeWindowStart,
      'timeWindowEnd': timeWindowEnd,
      'timingRelation': timingRelation,
      'frequency': frequency,
      'reminderTime': reminderTime,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class ScheduleLogModel {
  final String id;
  final String scheduleId;
  final DateTime scheduledDate;
  final String status;
  final DateTime? completedAt;
  final String? notes;
  final DateTime createdAt;

  ScheduleLogModel({
    required this.id,
    required this.scheduleId,
    required this.scheduledDate,
    required this.status,
    this.completedAt,
    this.notes,
    required this.createdAt,
  });

  factory ScheduleLogModel.fromJson(Map<String, dynamic> json) {
    return ScheduleLogModel(
      id: json['id'] ?? '',
      scheduleId: json['scheduleId'] ?? '',
      scheduledDate: DateTime.parse(json['scheduledDate'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'pending',
      completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
      notes: json['notes'],
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class MedicationModel {
  final String id;
  final String patientProfileId;
  final String name;
  final String dosage;
  final String? instructions;
  final String? imageUrl;
  final dynamic ocrRawData; // Using dynamic for JSON object
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ScheduleModel> schedules;

  MedicationModel({
    required this.id,
    required this.patientProfileId,
    required this.name,
    required this.dosage,
    this.instructions,
    this.imageUrl,
    this.ocrRawData,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.schedules = const [],
  });

  factory MedicationModel.fromJson(Map<String, dynamic> json) {
    return MedicationModel(
      id: json['id'] ?? '',
      patientProfileId: json['patientProfileId'] ?? '',
      name: json['name'] ?? '',
      dosage: json['dosage'] ?? '',
      instructions: json['instructions'],
      imageUrl: json['imageUrl'],
      ocrRawData: json['ocrRawData'],
      status: json['status'] ?? 'active',
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updatedAt'] ?? DateTime.now().toIso8601String()),
      schedules: (json['schedules'] as List<dynamic>?)
              ?.map((e) => ScheduleModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patientProfileId': patientProfileId,
      'name': name,
      'dosage': dosage,
      'instructions': instructions,
      'imageUrl': imageUrl,
      'ocrRawData': ocrRawData,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'schedules': schedules.map((e) => e.toJson()).toList(),
    };
  }
}

class PairingCodeModel {
  final String pairingCode;
  final DateTime expiresAt;

  PairingCodeModel({
    required this.pairingCode,
    required this.expiresAt,
  });

  factory PairingCodeModel.fromJson(Map<String, dynamic> json) {
    return PairingCodeModel(
      pairingCode: json['pairingCode'] ?? '',
      expiresAt: DateTime.parse(json['expiresAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}
