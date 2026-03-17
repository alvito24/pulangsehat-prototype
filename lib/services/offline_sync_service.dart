import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'medication_service.dart';

/// Service for handling offline medication logs and syncing when online
class OfflineSyncService {
  static const String _pendingLogsKey = 'pending_medication_logs';
  final MedicationService _medicationService = MedicationService();

  /// Save a medication log to pending queue (for offline use)
  Future<void> savePendingLog(Map<String, dynamic> log) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingLogs = await getPendingLogs();
      
      // Add timestamp if not present
      if (!log.containsKey('timestamp')) {
        log['timestamp'] = DateTime.now().toIso8601String();
      }
      
      pendingLogs.add(log);
      
      final logsJson = pendingLogs.map((e) => jsonEncode(e)).toList();
      await prefs.setStringList(_pendingLogsKey, logsJson);
      
      print('✅ Saved pending log: ${log['scheduleId']}');
    } catch (e) {
      print('❌ Error saving pending log: $e');
    }
  }

  /// Get all pending logs
  Future<List<Map<String, dynamic>>> getPendingLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logsJson = prefs.getStringList(_pendingLogsKey) ?? [];
      
      return logsJson
          .map((json) => jsonDecode(json) as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('❌ Error getting pending logs: $e');
      return [];
    }
  }

  /// Get count of pending logs
  Future<int> getPendingLogsCount() async {
    final logs = await getPendingLogs();
    return logs.length;
  }

  /// Sync all pending logs to server
  Future<SyncResult> syncPendingLogs() async {
    final pendingLogs = await getPendingLogs();
    
    if (pendingLogs.isEmpty) {
      return SyncResult(
        success: true,
        syncedCount: 0,
        failedCount: 0,
        message: 'No pending logs to sync',
      );
    }

    int syncedCount = 0;
    int failedCount = 0;
    final List<Map<String, dynamic>> failedLogs = [];

    for (var log in pendingLogs) {
      try {
        final scheduleId = log['scheduleId'] as String;
        final status = log['status'] as String;
        final notes = log['notes'] as String?;
        final scheduledDate = log['scheduledDate'] as String?;
        
        await _medicationService.logScheduleStatus(
          scheduleId,
          {
            'status': status,
            if (notes != null) 'notes': notes,
            if (scheduledDate != null) 'scheduledDate': scheduledDate,
          },
        );
        
        syncedCount++;
        print('✅ Synced log: $scheduleId');
      } catch (e) {
        failedCount++;
        failedLogs.add(log);
        print('❌ Failed to sync log: ${log['scheduleId']} - $e');
      }
    }

    // Update pending logs (keep only failed ones)
    await _updatePendingLogs(failedLogs);

    return SyncResult(
      success: failedCount == 0,
      syncedCount: syncedCount,
      failedCount: failedCount,
      message: failedCount == 0
          ? 'All logs synced successfully'
          : '$syncedCount synced, $failedCount failed',
    );
  }

  /// Clear all pending logs
  Future<void> clearPendingLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingLogsKey);
  }

  /// Update pending logs list
  Future<void> _updatePendingLogs(List<Map<String, dynamic>> logs) async {
    final prefs = await SharedPreferences.getInstance();
    
    if (logs.isEmpty) {
      await prefs.remove(_pendingLogsKey);
    } else {
      final logsJson = logs.map((e) => jsonEncode(e)).toList();
      await prefs.setStringList(_pendingLogsKey, logsJson);
    }
  }

  /// Check if there are pending logs
  Future<bool> hasPendingLogs() async {
    final count = await getPendingLogsCount();
    return count > 0;
  }
}

/// Result of sync operation
class SyncResult {
  final bool success;
  final int syncedCount;
  final int failedCount;
  final String message;

  SyncResult({
    required this.success,
    required this.syncedCount,
    required this.failedCount,
    required this.message,
  });
}
