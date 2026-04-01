import './api/api_client.dart';

class ApiNotificationService {
  final ApiClient _apiClient = ApiClient();

  Future<List<dynamic>> getNotifications() async {
    try {
      final response = await _apiClient.get(
        '/notifications',
        requiresAuth: true,
      );
      
      // Response is always Map<String, dynamic> from ApiClient
      if (response.containsKey('data') && response['data'] is List) {
        return List<dynamic>.from(response['data']);
      } else if (response.containsKey('data')) {
        // If data exists but not a list, wrap it
        return [response['data']];
      }
      
      return [];
    } catch (e) {
      // print("Error loading notifications: $e");
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.get(
        '/notifications/unread-count',
        requiresAuth: true,
      );
      
      // Response is Map<String, dynamic>
      if (response.containsKey('count')) {
        return response['count'] as int;
      } else if (response.containsKey('data') && response['data'] is Map && response['data'].containsKey('count')) {
        return response['data']['count'] as int;
      }
      
      return 0;
    } catch (e) {
      // print("Error getting unread count: $e");
      return 0;
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _apiClient.put(
        '/notifications/$id/read',
        requiresAuth: true,
      );
    } catch (e) {
      // print("Error marking notification as read: $e");
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _apiClient.put(
        '/notifications/read-all',
        requiresAuth: true,
      );
    } catch (e) {
      // print("Error marking all as read: $e");
    }
  }

  Future<void> sendManualReminder({
    required String patientUserId,
    String? message,
    String? scheduleId,
  }) async {
    final body = {
      'patientUserId': patientUserId,
      if (message != null) 'message': message,
      if (scheduleId != null) 'scheduleId': scheduleId,
    };

    await _apiClient.post(
      '/notifications/send-reminder',
      body: body,
      requiresAuth: true,
    );
  }
}
