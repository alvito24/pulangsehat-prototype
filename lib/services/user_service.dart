import '../services/api/api_client.dart';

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
}
