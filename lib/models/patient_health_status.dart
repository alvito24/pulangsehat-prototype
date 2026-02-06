class PatientHealthStatus {
  final PatientInfo patient;
  final HealthMetrics healthMetrics;
  final TodaySchedule todaySchedule;
  final List<TodayMedication> todayMedications;
  final List<MissedSchedule> missedSchedules;
  final List<WeeklyAdherence> weeklyAdherence;

  PatientHealthStatus({
    required this.patient,
    required this.healthMetrics,
    required this.todaySchedule,
    this.todayMedications = const [],
    required this.missedSchedules,
    required this.weeklyAdherence,
  });

  factory PatientHealthStatus.fromJson(Map<String, dynamic> json) {
    return PatientHealthStatus(
      patient: PatientInfo.fromJson(json['patient']),
      healthMetrics: HealthMetrics.fromJson(json['healthMetrics']),
      todaySchedule: TodaySchedule.fromJson(json['todaySchedule']),
      todayMedications: (json['todayMedications'] as List?)
              ?.map((e) => TodayMedication.fromJson(e))
              .toList() ??
          [],
      missedSchedules: (json['missedSchedules'] as List)
          .map((e) => MissedSchedule.fromJson(e))
          .toList(),
      weeklyAdherence: (json['weeklyAdherence'] as List)
          .map((e) => WeeklyAdherence.fromJson(e))
          .toList(),
    );
  }
}

class PatientInfo {
  final String id;
  final String name;
  final String? email;
  final DateTime? dateOfBirth;

  PatientInfo({
    required this.id,
    required this.name,
    this.email,
    this.dateOfBirth,
  });

  factory PatientInfo.fromJson(Map<String, dynamic> json) {
    return PatientInfo(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'])
          : null,
    );
  }
}

class HealthMetrics {
  final int adherenceRate;
  final int todayAdherence;
  final int activeMedications;
  final int recentConsultations;
  final int missedMedications;

  HealthMetrics({
    required this.adherenceRate,
    required this.todayAdherence,
    required this.activeMedications,
    required this.recentConsultations,
    required this.missedMedications,
  });

  factory HealthMetrics.fromJson(Map<String, dynamic> json) {
    return HealthMetrics(
      adherenceRate: json['adherenceRate'],
      todayAdherence: json['todayAdherence'],
      activeMedications: json['activeMedications'],
      recentConsultations: json['recentConsultations'],
      missedMedications: json['missedMedications'],
    );
  }
}

class TodaySchedule {
  final int completed;
  final int total;
  final List<ScheduleItem> schedules;

  TodaySchedule({
    required this.completed,
    required this.total,
    required this.schedules,
  });

  factory TodaySchedule.fromJson(Map<String, dynamic> json) {
    return TodaySchedule(
      completed: json['completed'],
      total: json['total'],
      schedules: (json['schedules'] as List)
          .map((e) => ScheduleItem.fromJson(e))
          .toList(),
    );
  }
}

class ScheduleItem {
  final String time;
  final String status;
  final DateTime? completedAt;

  ScheduleItem({
    required this.time,
    required this.status,
    this.completedAt,
  });

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      time: json['time'],
      status: json['status'],
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
    );
  }
}

class MissedSchedule {
  final String scheduleId;
  final String medicationName;
  final String dosage;
  final String scheduledTime;
  final DateTime date;

  MissedSchedule({
    required this.scheduleId,
    required this.medicationName,
    required this.dosage,
    required this.scheduledTime,
    required this.date,
  });

  factory MissedSchedule.fromJson(Map<String, dynamic> json) {
    return MissedSchedule(
      scheduleId: json['scheduleId'] ?? '',
      medicationName: json['medicationName'],
      dosage: json['dosage'],
      scheduledTime: json['scheduledTime'],
      date: DateTime.parse(json['date']),
    );
  }
}

class WeeklyAdherence {
  final String date;
  final int adherenceRate;
  final int completed;
  final int total;

  WeeklyAdherence({
    required this.date,
    required this.adherenceRate,
    required this.completed,
    required this.total,
  });

  factory WeeklyAdherence.fromJson(Map<String, dynamic> json) {
    return WeeklyAdherence(
      date: json['date'],
      adherenceRate: json['adherenceRate'],
      completed: json['completed'],
      total: json['total'],
    );
  }
}

class TodayMedication {
  final String medicationId;
  final String medicationName;
  final String dosage;
  final int completed;
  final int total;
  final List<MedicationScheduleDetail> schedules;

  TodayMedication({
    required this.medicationId,
    required this.medicationName,
    required this.dosage,
    required this.completed,
    required this.total,
    required this.schedules,
  });

  factory TodayMedication.fromJson(Map<String, dynamic> json) {
    return TodayMedication(
      medicationId: json['medicationId'] ?? '',
      medicationName: json['medicationName'] ?? '',
      dosage: json['dosage'] ?? '',
      completed: json['completed'] ?? 0,
      total: json['total'] ?? 0,
      schedules: (json['schedules'] as List?)
              ?.map((e) => MedicationScheduleDetail.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class MedicationScheduleDetail {
  final String scheduleId;
  final String time;
  final String timeWindowStart;
  final String timeWindowEnd;
  final String status;

  MedicationScheduleDetail({
    required this.scheduleId,
    required this.time,
    required this.timeWindowStart,
    required this.timeWindowEnd,
    required this.status,
  });

  factory MedicationScheduleDetail.fromJson(Map<String, dynamic> json) {
    return MedicationScheduleDetail(
      scheduleId: json['scheduleId'] ?? '',
      time: json['time'] ?? '',
      timeWindowStart: json['timeWindowStart'] ?? '',
      timeWindowEnd: json['timeWindowEnd'] ?? '',
      status: json['status'] ?? 'pending',
    );
  }
}
