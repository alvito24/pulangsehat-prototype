import '../services/api/api_client.dart';
import '../models/patient_health_status.dart';

class UserService {
  final ApiClient _client = ApiClient();

  /// Get list of patients for the current caregiver
  Future<List<Map<String, dynamic>>> getCaregiverPatients() async {
    try {
      final response = await _client.get('/users/patients');
      
      if (response['data'] is List) {
        return List<Map<String, dynamic>>.from(response['data']);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to load patients: $e');
    }
  }

  /// Get health status for a specific patient
  Future<PatientHealthStatus> getPatientHealthStatus(String patientUserId) async {
    try {
      final response = await _client.get('/users/patients/$patientUserId/health-status');
      return PatientHealthStatus.fromJson(response['data']);
    } catch (e) {
      throw Exception('Failed to load patient health status: $e');
    }
  }

  /// Get medical report for a specific patient
  Future<Map<String, dynamic>> getMedicalReport(String patientUserId) async {
    try {
      final response = await _client.get('/users/patients/$patientUserId/medical-report');
      return response['data'] ?? response;
    } catch (e) {
      throw Exception('Failed to load medical report: $e');
    }
  }
}
