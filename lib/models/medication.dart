enum MedicationStatus { pending, completed, missed }

class Medication {
  final String id;
  final String name;
  final String dose;
  final String frequency;
  final String timeOfDay;
  final String instructions;
  final DateTime scheduledTime;
  MedicationStatus status;

  Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.frequency,
    required this.timeOfDay,
    required this.instructions,
    required this.scheduledTime,
    this.status = MedicationStatus.pending,
  });

  Medication copyWith({
    String? id,
    String? name,
    String? dose,
    String? frequency,
    String? timeOfDay,
    String? instructions,
    DateTime? scheduledTime,
    MedicationStatus? status,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      dose: dose ?? this.dose,
      frequency: frequency ?? this.frequency,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      instructions: instructions ?? this.instructions,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      status: status ?? this.status,
    );
  }

  String get formattedTime {
    final hour = scheduledTime.hour.toString().padLeft(2, '0');
    final minute = scheduledTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String get statusText {
    switch (status) {
      case MedicationStatus.pending:
        return 'Belum diminum';
      case MedicationStatus.completed:
        return 'Selesai';
      case MedicationStatus.missed:
        return 'Terlewat';
    }
  }
}
