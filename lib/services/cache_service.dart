import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const String _patientsComplianceKey = 'patients_compliance_cache';
  static const String _patientsComplianceTimestampKey = 'patients_compliance_timestamp';
  static const int _cacheExpiryMinutes = 5; // Cache expires after 5 minutes

  /// Get cached patients compliance data
  static Future<Map<String, Map<String, dynamic>>?> getCachedPatientsCompliance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Check if cache exists and is not expired
      final timestamp = prefs.getInt(_patientsComplianceTimestampKey);
      if (timestamp == null) return null;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      final difference = now.difference(cacheTime).inMinutes;
      
      if (difference > _cacheExpiryMinutes) {
        // Cache expired, remove it
        await clearPatientsComplianceCache();
        return null;
      }
      
      // Cache is valid, return data
      final cachedData = prefs.getString(_patientsComplianceKey);
      if (cachedData == null) return null;
      
      final Map<String, dynamic> decoded = jsonDecode(cachedData);
      return decoded.map((key, value) => MapEntry(key, Map<String, dynamic>.from(value)));
    } catch (e) {
      // If any error occurs, return null to fetch fresh data
      return null;
    }
  }

  /// Cache patients compliance data
  static Future<void> cachePatientsCompliance(Map<String, Map<String, dynamic>> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(data);
      
      await prefs.setString(_patientsComplianceKey, encoded);
      await prefs.setInt(_patientsComplianceTimestampKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Silently fail if caching doesn't work
    }
  }

  /// Clear patients compliance cache
  static Future<void> clearPatientsComplianceCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_patientsComplianceKey);
      await prefs.remove(_patientsComplianceTimestampKey);
    } catch (e) {
      // Silently fail
    }
  }

  /// Check if cache is valid (not expired)
  static Future<bool> isCacheValid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt(_patientsComplianceTimestampKey);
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