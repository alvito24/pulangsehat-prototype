class MedicalReport {
  final PatientInfo patient;
  final CaregiverInfo? caregiver;
  final ReportPeriod period;
  final ReportSummary summary;
  final List<DailyAdherence> dailyAdherence;
  final List<Incident> incidents;
  final List<MedicationInfo> medications;

  MedicalReport({
    required this.patient,
    this.caregiver,
    required this.period,
    required this.summary,
    required this.dailyAdherence,
    required this.incidents,
    required this.medications,
  });

  factory MedicalReport.fromJson(Map<String, dynamic> json) {
    return MedicalReport(
      patient: PatientInfo.fromJson(json['patient']),
      caregiver: json['caregiver'] != null 
          ? CaregiverInfo.fromJson(json['caregiver']) 
          : null,
      period: ReportPeriod.fromJson(json['period']),
      summary: ReportSummary.fromJson(json['summary']),
      dailyAdherence: (json['dailyAdherence'] as List)
          .map((e) => DailyAdherence.fromJson(e))
          .toList(),
      incidents: (json['incidents'] as List)
          .map((e) => Incident.fromJson(e))
          .toList(),
      medications: (json['medications'] as List)
          .map((e) => MedicationInfo.fromJson(e))
          .toList(),
    );
  }
}

class PatientInfo {
  final String name;
  final DateTime? dateOfBirth;

  PatientInfo({required this.name, this.dateOfBirth});

  factory PatientInfo.fromJson(Map<String, dynamic> json) {
    return PatientInfo(
      name: json['name'],
      dateOfBirth: json['dateOfBirth'] != null 
          ? DateTime.parse(json['dateOfBirth']) 
          : null,
    );
  }
}

class CaregiverInfo {
  final String name;

  CaregiverInfo({required this.name});

  factory CaregiverInfo.fromJson(Map<String, dynamic> json) {
    return CaregiverInfo(name: json['name']);
  }
}

class ReportPeriod {
  final String month;
  final int year;
  final String startDate;
  final String endDate;

  ReportPeriod({
    required this.month,
    required this.year,
    required this.startDate,
    required this.endDate,
  });

  factory ReportPeriod.fromJson(Map<String, dynamic> json) {
    return ReportPeriod(
      month: json['month'],
      year: json['year'],
      startDate: json['startDate'],
      endDate: json['endDate'],
    );
  }
}

class ReportSummary {
  final int adherenceRate;
  final int totalSchedules;
  final int completedSchedules;
  final int skippedSchedules;
  final int activeMedications;

  ReportSummary({
    required this.adherenceRate,
    required this.totalSchedules,
    required this.completedSchedules,
    required this.skippedSchedules,
    required this.activeMedications,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      adherenceRate: json['adherenceRate'],
      totalSchedules: json['totalSchedules'],
      completedSchedules: json['completedSchedules'],
      skippedSchedules: json['skippedSchedules'],
      activeMedications: json['activeMedications'],
    );
  }
}

class DailyAdherence {
  final String date;
  final int adherenceRate;
  final int completed;
  final int total;

  DailyAdherence({
    required this.date,
    required this.adherenceRate,
    required this.completed,
    required this.total,
  });

  factory DailyAdherence.fromJson(Map<String, dynamic> json) {
    return DailyAdherence(
      date: json['date'],
      adherenceRate: json['adherenceRate'],
      completed: json['completed'],
      total: json['total'],
    );
  }
}

class Incident {
  final DateTime date;
  final String medicationName;
  final String scheduledTime;
  final String note;

  Incident({
    required this.date,
    required this.medicationName,
    required this.scheduledTime,
    required this.note,
  });

  factory Incident.fromJson(Map<String, dynamic> json) {
    return Incident(
      date: DateTime.parse(json['date']),
      medicationName: json['medicationName'],
      scheduledTime: json['scheduledTime'],
      note: json['note'],
    );
  }
}

class MedicationInfo {
  final String name;
  final String dosage;
  final String frequency;
  final String schedules;

  MedicationInfo({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.schedules,
  });

  factory MedicationInfo.fromJson(Map<String, dynamic> json) {
    return MedicationInfo(
      name: json['name'],
      dosage: json['dosage'],
      frequency: json['frequency'],
      schedules: json['schedules'],
    );
  }
}
