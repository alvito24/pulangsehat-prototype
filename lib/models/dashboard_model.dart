import 'medication_model.dart';

class ScheduleItem {
  final String id;
  final String timeOfDay;
  final String timeWindowStart;
  final String timeWindowEnd;
  final String medicationName;
  final String dosage;
  final String imageUrl;
  final String timingRelation;
  final String frequency;
  final String? reminderTime;
  final String todayStatus;
  final String? instructions;
  final String? patientName;
  final String? patientId;

  ScheduleItem({
    required this.id,
    required this.timeOfDay,
    this.timeWindowStart = '',
    this.timeWindowEnd = '',
    required this.medicationName,
    required this.dosage,
    required this.imageUrl,
    required this.timingRelation,
    required this.frequency,
    this.reminderTime,
    this.todayStatus = 'pending',
    this.instructions,
    this.patientName,
    this.patientId,
  });

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id'] ?? '',
      timeOfDay: json['timeOfDay'] ?? '',
      timeWindowStart: json['timeWindowStart'] ?? json['timeOfDay'] ?? '',
      timeWindowEnd: json['timeWindowEnd'] ?? '',
      medicationName: json['medicationName'] ?? '',
      dosage: json['dosage'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      timingRelation: json['timingRelation'] ?? '',
      frequency: json['frequency'] ?? '',
      reminderTime: json['reminderTime'],
      todayStatus: json['todayStatus'] ?? 'pending',
      instructions: json['instructions'],
      patientName: json['patientName'],
      patientId: json['patientId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timeOfDay': timeOfDay,
      'timeWindowStart': timeWindowStart,
      'timeWindowEnd': timeWindowEnd,
      'medicationName': medicationName,
      'dosage': dosage,
      'imageUrl': imageUrl,
      'timingRelation': timingRelation,
      'frequency': frequency,
      'reminderTime': reminderTime,
      'todayStatus': todayStatus,
      'instructions': instructions,
      'patientName': patientName,
      'patientId': patientId,
    };
  }
}

class PatientData {
  final String id;
  final String name;
  final String userId;
  final String? profileImage;
  final List<ScheduleItem> schedules;
  final List<MedicationModel> medications;

  PatientData({
    required this.id,
    required this.name,
    required this.userId,
    this.profileImage,
    required this.schedules,
    this.medications = const [],
  });

  factory PatientData.fromJson(Map<String, dynamic> json) {
    final patient = json['patient'] ?? {};
    return PatientData(
      id: patient['id'] ?? '',
      name: patient['name'] ?? '',
      userId: patient['userId'] ?? '',
      profileImage: patient['profileImage']?.toString(),
      schedules: (json['schedules'] as List<dynamic>?)
              ?.map((e) => ScheduleItem.fromJson(e))
              .toList() ??
          [],
      medications: (json['medications'] as List<dynamic>?)
              ?.map((e) => MedicationModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient': {
        'id': id,
        'name': name,
        'userId': userId,
        'profileImage': profileImage,
      },
      'schedules': schedules.map((e) => e.toJson()).toList(),
      'medications': medications.map((e) => e.toJson()).toList(),
    };
  }
  
  /// Get full profile image URL
  String? get profileImageUrl {
    if (profileImage == null || profileImage!.isEmpty) return null;

    // If already a full URL, return as is
    if (profileImage!.startsWith('http://') ||
        profileImage!.startsWith('https://')) {
      return profileImage;
    }

    // Remove leading slash if present
    final cleanPath = profileImage!.startsWith('/')
        ? profileImage!.substring(1)
        : profileImage!;

    // Construct full URL (assuming same base URL as API)
    return 'https://pulangsehat-api.up.railway.app/$cleanPath';
  }
}

class CaregiverDashboardModel {
  final List<ScheduleItem> upcomingSchedules;
  final List<PatientData> patients;

  CaregiverDashboardModel({
    required this.upcomingSchedules,
    required this.patients,
  });

  factory CaregiverDashboardModel.fromJson(Map<String, dynamic> json) {
    return CaregiverDashboardModel(
      upcomingSchedules: (json['upcomingSchedules'] as List<dynamic>?)
              ?.map((e) => ScheduleItem.fromJson(e))
              .toList() ??
          [],
      patients: (json['patients'] as List<dynamic>?)
              ?.map((e) => PatientData.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'upcomingSchedules': upcomingSchedules.map((e) => e.toJson()).toList(),
      'patients': patients.map((e) => e.toJson()).toList(),
    };
  }
}

class PatientDashboardModel {
  final ScheduleItem? nextDose;
  final List<ScheduleItem> schedule;

  PatientDashboardModel({
    this.nextDose,
    required this.schedule,
  });

  factory PatientDashboardModel.fromJson(Map<String, dynamic> json) {
    return PatientDashboardModel(
      nextDose: json['nextDose'] != null
          ? ScheduleItem.fromJson(json['nextDose'])
          : null,
      schedule: (json['schedule'] as List<dynamic>?)
              ?.map((e) => ScheduleItem.fromJson(e))
              .toList() ??
          [],
    );
  }
}
