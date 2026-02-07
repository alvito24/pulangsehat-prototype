import '../models/activity_task.dart';
import '../models/activity_completion_log.dart';
import 'api/api_client.dart';

class ActivityTaskService {
  final ApiClient _client = ApiClient();

  /// Create activity task
  Future<ActivityTask> createTask(Map<String, dynamic> data) async {
    final response = await _client.post(
      '/activity-tasks',
      body: data,
      requiresAuth: true,
    );
    return ActivityTask.fromJson(response['data']);
  }

  /// Get all activity tasks
  Future<List<ActivityTask>> getTasks({
    String? activityType,
    bool? isActive,
  }) async {
    final queryParams = <String, String>{};
    if (activityType != null) queryParams['activityType'] = activityType;
    if (isActive != null) queryParams['isActive'] = isActive.toString();

    final response = await _client.get(
      '/activity-tasks',
      queryParams: queryParams,
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => ActivityTask.fromJson(e))
        .toList();
  }

  /// Get dashboard summary
  Future<Map<String, dynamic>> getDashboardSummary() async {
    final response = await _client.get(
      '/activity-tasks/dashboard',
      requiresAuth: true,
    );
    return {
      'todayTasks': (response['data']['todayTasks'] as List)
          .map((e) => ActivityTask.fromJson(e))
          .toList(),
      'completedToday': response['data']['completedToday'],
      'totalActive': response['data']['totalActive'],
    };
  }

  /// Get today's tasks
  Future<List<ActivityTask>> getTodayTasks() async {
    final summary = await getDashboardSummary();
    return summary['todayTasks'] as List<ActivityTask>;
  }

  /// Update activity task
  Future<ActivityTask> updateTask(String id, Map<String, dynamic> data) async {
    final response = await _client.patch(
      '/activity-tasks/$id',
      body: data,
      requiresAuth: true,
    );
    return ActivityTask.fromJson(response['data']);
  }

  /// Delete activity task
  Future<void> deleteTask(String id) async {
    await _client.delete(
      '/activity-tasks/$id',
      requiresAuth: true,
    );
  }

  /// Mark task as complete
  Future<ActivityCompletionLog> completeTask(
    String id, {
    int? actualValue,
    String? actualUnit,
    String? notes,
  }) async {
    final response = await _client.post(
      '/activity-tasks/$id/complete',
      body: {
        'actualValue': actualValue,
        'actualUnit': actualUnit,
        'notes': notes,
      },
      requiresAuth: true,
    );
    return ActivityCompletionLog.fromJson(response['data']);
  }

  /// Skip task
  Future<ActivityCompletionLog> skipTask(String id, {String? notes}) async {
    final response = await _client.post(
      '/activity-tasks/$id/skip',
      body: {'notes': notes},
      requiresAuth: true,
    );
    return ActivityCompletionLog.fromJson(response['data']);
  }

  /// Get completion history
  Future<List<ActivityCompletionLog>> getCompletionHistory(String id) async {
    final response = await _client.get(
      '/activity-tasks/$id/history',
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => ActivityCompletionLog.fromJson(e))
        .toList();
  }
}
