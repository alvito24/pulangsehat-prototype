import 'dart:io';
import '../models/dashboard_model.dart';
import '../models/medication_model.dart';
import 'api/api_client.dart';

class MedicationService {
  final ApiClient _client = ApiClient();

  /// Scan medication image
  Future<ScanResponseModel> scanMedication(
    File image,
    String patientProfileId,
  ) async {
    final response = await _client.postMultipart(
      '/medications/scan',
      file: image,
      fieldName: 'image',
      fields: {'patientProfileId': patientProfileId},
    );
    return ScanResponseModel.fromJson(response['data']);
  }

  /// Create confirmed medication
  Future<MedicationModel> createMedication(Map<String, dynamic> data) async {
    final response = await _client.post(
      '/medications',
      body: data,
      requiresAuth: true,
    );
    return MedicationModel.fromJson(response['data']);
  }

  /// Create multiple medications at once
  Future<List<MedicationModel>> createMedicationsBulk(
    Map<String, dynamic> bulkData,
  ) async {
    final response = await _client.post(
      '/medications/bulk',
      body: bulkData,
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => MedicationModel.fromJson(e))
        .toList();
  }

  /// Get patient medications
  Future<List<MedicationModel>> getMedications(String patientProfileId) async {
    final response = await _client.get(
      '/medications/patient/$patientProfileId',
      requiresAuth: true,
    );
    final data = response['data'];
    if (data is List) {
      return data.map((e) => MedicationModel.fromJson(e)).toList();
    }
    // print("Warning: getMedications expected List but got ${data.runtimeType}");
    return [];
  }

  /// Generate pairing code (Caregiver)
  Future<PairingCodeModel> generatePairingCode(String patientProfileId) async {
    final response = await _client.post(
      '/medications/pairing/generate',
      body: {'patientProfileId': patientProfileId},
      requiresAuth: true,
    );
    return PairingCodeModel.fromJson(response['data']);
  }

  /// Pair device (Patient)
  Future<Map<String, dynamic>> pairDevice(String pairingCode) async {
    final response = await _client.post(
      '/medications/pairing/pair',
      body: {'pairingCode': pairingCode},
      requiresAuth: true,
    );
    return response['data'];
  }

  /// Get Patient Dashboard
  Future<PatientDashboardModel> getPatientDashboard(
    String patientProfileId,
  ) async {
    final response = await _client.get(
      '/medications/dashboard/patient/$patientProfileId',
      requiresAuth: true,
    );
    return PatientDashboardModel.fromJson(response['data']);
  }

  /// Get Caregiver Dashboard (Typed)
  Future<CaregiverDashboardModel> getCaregiverDashboard() async {
    final response = await _client.get(
      '/medications/dashboard/caregiver',
      requiresAuth: true,
    );

    // The response['data'] should match the structure of CaregiverDashboardResponseDto
    return CaregiverDashboardModel.fromJson(response['data']);
  }

  /// Update medication
  Future<MedicationModel> updateMedication(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.put(
      '/medications/$id',
      body: data,
      requiresAuth: true,
    );
    return MedicationModel.fromJson(response['data']);
  }

  /// Delete medication
  Future<void> deleteMedication(String id) async {
    await _client.delete('/medications/$id', requiresAuth: true);
  }

  /// Update schedule details
  Future<ScheduleModel> updateSchedule(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.put(
      '/medications/schedules/$id',
      body: data,
      requiresAuth: true,
    );
    return ScheduleModel.fromJson(response['data']);
  }

  /// Log schedule status (completed/skipped)
  Future<ScheduleLogModel> logScheduleStatus(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.post(
      '/medications/schedules/$id/log',
      body: data,
      requiresAuth: true,
    );
    return ScheduleLogModel.fromJson(response['data']);
  }

  /// Update schedule status (helper alias for logScheduleStatus)
  Future<void> updateScheduleStatus(
    String id,
    String status,
    String? notes,
  ) async {
    await logScheduleStatus(id, {
      'status': status,
      'notes': notes,
      'takenAt': DateTime.now().toIso8601String(),
    });
  }

  /// Get schedule history
  Future<List<ScheduleLogModel>> getScheduleHistory(String id) async {
    final response = await _client.get(
      '/medications/schedules/$id/history',
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => ScheduleLogModel.fromJson(e))
        .toList();
  }

  /// Set reminder for schedule
  Future<ScheduleModel> setScheduleReminder(
    String id,
    String reminderTime,
  ) async {
    final response = await _client.put(
      '/medications/schedules/$id/reminder',
      body: {'reminderTime': reminderTime},
      requiresAuth: true,
    );
    return ScheduleModel.fromJson(response['data']);
  }

  // --- Home Screen Methods ---

  /// Get today's medication schedule for the current user
  Future<Map<String, dynamic>> getTodaySchedule() async {
    final response = await _client.get(
      '/medications/schedule/today',
      requiresAuth: true,
    );
    return response['data'] ?? {};
  }

  /// Get medication schedule for a specific date
  Future<Map<String, dynamic>> getScheduleByDate(DateTime date) async {
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final response = await _client.get(
      '/medications/schedule',
      queryParams: {'date': dateStr},
      requiresAuth: true,
    );
    return response['data'] ?? {};
  }

  /// Confirm a medication schedule as taken
  Future<Map<String, dynamic>> confirmScheduleTaken(String scheduleId) async {
    final response = await _client.patch(
      '/medications/schedule/$scheduleId/confirm',
      requiresAuth: true,
    );
    return response['data'] ?? {};
  }

  /// Get medication detail by ID (for Home Screen bottom sheet)
  Future<Map<String, dynamic>> getHomeMedicationDetail(
    String medicationId,
  ) async {
    final response = await _client.get(
      '/medications/$medicationId',
      requiresAuth: true,
    );
    return response['data'] ?? {};
  }
}
