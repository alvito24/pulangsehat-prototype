import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/env_config.dart';
import '../services/storage/secure_storage.dart';

class ApiNotificationService {
  final SecureStorage _storage = SecureStorage();

  Future<List<dynamic>> getNotifications() async {
    final token = await _storage.getToken();
    if (token == null) return [];

    final response = await http.get(
      Uri.parse('${EnvConfig.baseUrl}/notifications'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      // print("Debugging Notifications API: $decoded");
      
      if (decoded is List) {
        return List<dynamic>.from(decoded);
      } else if (decoded is Map && decoded.containsKey('data') && decoded['data'] is List) {
        return List<dynamic>.from(decoded['data']);
      } else {
         // print("API Error: Expected List or {data: List} but got ${decoded.runtimeType}");
         // Attempt to return empty list to prevent crash
         return [];
      }
    } else {
      throw Exception('Failed to load notifications: ${response.statusCode}');
    }
  }

  Future<int> getUnreadCount() async {
    final token = await _storage.getToken();
    if (token == null) return 0;

    final response = await http.get(
      Uri.parse('${EnvConfig.baseUrl}/notifications/unread-count'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // print("Debugging Unread Count API: $data");
      
      if (data is Map && data.containsKey('count')) {
         return data['count'] as int;
      } else if (data is Map && data.containsKey('data') && data['data'] is Map && data['data'].containsKey('count')) {
         return data['data']['count'] as int;
      }
      
      return 0;
    } else {
      return 0;
    }
  }

  Future<void> markAsRead(String id) async {
    final token = await _storage.getToken();
    if (token == null) return;

    await http.put(
      Uri.parse('${EnvConfig.baseUrl}/notifications/$id/read'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
  }

  Future<void> markAllAsRead() async {
    final token = await _storage.getToken();
    if (token == null) return;

    await http.put(
      Uri.parse('${EnvConfig.baseUrl}/notifications/read-all'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
  }

  Future<void> sendManualReminder({
    required String patientUserId,
    String? message,
    String? scheduleId,
  }) async {
    final token = await _storage.getToken();
    if (token == null) throw Exception('Not authenticated');

    final body = {
      'patientUserId': patientUserId,
      if (message != null) 'message': message,
      if (scheduleId != null) 'scheduleId': scheduleId,
    };

    final response = await http.post(
      Uri.parse('${EnvConfig.baseUrl}/notifications/send-reminder'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to send reminder: ${response.statusCode}');
    }
  }
}
