import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;
import '../core/config/env_config.dart';
import 'storage/secure_storage.dart';

class TimezoneService {
  static final TimezoneService _instance = TimezoneService._internal();
  factory TimezoneService() => _instance;
  TimezoneService._internal();

  final SecureStorage _storage = SecureStorage();
  String? _currentTimezone;

  /// Get current device timezone
  Future<String> getDeviceTimezone() async {
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      debugPrint('[TimezoneService] Device timezone: $timeZoneName');
      _currentTimezone = timeZoneName;
      return timeZoneName;
    } catch (e) {
      debugPrint('[TimezoneService] Error getting timezone: $e');
      _currentTimezone = 'Asia/Jakarta'; // Default fallback
      return 'Asia/Jakarta';
    }
  }

  /// Sync timezone to backend
  Future<bool> syncTimezoneToBackend(String timezone) async {
    try {
      final token = await _storage.getToken();
      
      if (token == null) {
        debugPrint('[TimezoneService] No token found, skipping sync');
        return false;
      }

      final response = await http.put(
        Uri.parse('${EnvConfig.baseUrl}/users/timezone'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'timezone': timezone}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        debugPrint('[TimezoneService] ✅ Timezone synced successfully: $timezone');
        return true;
      } else {
        debugPrint('[TimezoneService] ❌ Failed to sync timezone: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('[TimezoneService] ❌ Error syncing timezone: $e');
      return false;
    }
  }

  /// Initialize and sync timezone
  Future<void> initializeAndSync() async {
    final timezone = await getDeviceTimezone();
    await syncTimezoneToBackend(timezone);
  }

  /// Get timezone offset string for display (e.g., "UTC+7")
  String getTimezoneOffset(String timezone) {
    final offsets = {
      'Asia/Jakarta': 'UTC+7',
      'Asia/Pontianak': 'UTC+7',
      'Asia/Makassar': 'UTC+8',
      'Asia/Ujung_Pandang': 'UTC+8',
      'Asia/Jayapura': 'UTC+9',
      'Asia/Singapore': 'UTC+8',
    };
    return offsets[timezone] ?? 'UTC+7';
  }

  /// Get current timezone
  String? get currentTimezone => _currentTimezone;
}
