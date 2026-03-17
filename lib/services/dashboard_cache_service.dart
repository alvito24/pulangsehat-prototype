import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dashboard_model.dart';

class DashboardCacheService {
  static const String _dashboardKey = 'caregiver_dashboard_cache';
  static const String _dashboardTimestampKey = 'caregiver_dashboard_timestamp';
  static const int _cacheExpiryMinutes = 3; // Cache expires after 3 minutes

  /// Get cached dashboard data
  static Future<CaregiverDashboardModel?> getCachedDashboard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Check if cache exists and is not expired
      final timestamp = prefs.getInt(_dashboardTimestampKey);
      if (timestamp == null) return null;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      final difference = now.difference(cacheTime).inMinutes;
      
      if (difference > _cacheExpiryMinutes) {
        // Cache expired, remove it
        await clearDashboardCache();
        return null;
      }
      
      // Cache is valid, return data
      final cachedData = prefs.getString(_dashboardKey);
      if (cachedData == null) return null;
      
      final Map<String, dynamic> decoded = jsonDecode(cachedData);
      return CaregiverDashboardModel.fromJson(decoded);
    } catch (e) {
      // If any error occurs, return null to fetch fresh data
      return null;
    }
  }

  /// Cache dashboard data
  static Future<void> cacheDashboard(CaregiverDashboardModel dashboard) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(dashboard.toJson());
      
      await prefs.setString(_dashboardKey, encoded);
      await prefs.setInt(_dashboardTimestampKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Silently fail if caching doesn't work
    }
  }

  /// Clear dashboard cache
  static Future<void> clearDashboardCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_dashboardKey);
      await prefs.remove(_dashboardTimestampKey);
    } catch (e) {
      // Silently fail
    }
  }

  /// Check if cache is valid (not expired)
  static Future<bool> isCacheValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt(_dashboardTimestampKey);
      if (timestamp == null) return false;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      final difference = now.difference(cacheTime).inMinutes;
      
      return difference <= _cacheExpiryMinutes;
    } catch (e) {
      return false;
    }
  }
}