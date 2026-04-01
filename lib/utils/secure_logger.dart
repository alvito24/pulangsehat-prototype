import 'package:flutter/foundation.dart';

/// Secure logger that redacts PII in production builds
/// 
/// Usage:
/// ```dart
/// SecureLogger.log('Patient name: ${SecureLogger.redact(patientName)}');
/// SecureLogger.logMedication(medicationName, patientName);
/// ```
class SecureLogger {
  /// Redact sensitive data in production mode
  static String redact(String? value) {
    if (value == null || value.isEmpty) return '[EMPTY]';
    
    // In debug mode, show actual value
    if (kDebugMode) {
      return value;
    }
    
    // In release mode, redact PII
    return '[REDACTED]';
  }
  
  /// Safe logging with automatic PII redaction
  static void log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
    // In release mode, don't log at all (or send to secure logging service)
  }
  
  /// Log medication event with PII protection
  static void logMedication({
    required String event,
    String? medicationName,
    String? patientName,
    String? scheduleId,
    String? status,
  }) {
    if (kDebugMode) {
      debugPrint('[$event] Medication: $medicationName, Patient: $patientName, Schedule: $scheduleId, Status: $status');
    } else {
      // In production, only log non-PII data
      debugPrint('[$event] Schedule: $scheduleId, Status: $status');
    }
  }
  
  /// Log WebSocket event with PII protection
  static void logSocket({
    required String event,
    Map<String, dynamic>? data,
  }) {
    if (kDebugMode) {
      debugPrint('[Socket] $event: $data');
    } else {
      // In production, redact PII fields
      final safeData = data != null ? _redactPIIFromMap(data) : null;
      debugPrint('[Socket] $event: $safeData');
    }
  }
  
  /// Redact PII fields from map
  static Map<String, dynamic> _redactPIIFromMap(Map<String, dynamic> data) {
    final redacted = Map<String, dynamic>.from(data);
    
    // List of PII fields to redact
    const piiFields = [
      'patientName',
      'medicationName',
      'name',
      'email',
      'phone',
      'phoneNumber',
      'address',
    ];
    
    for (var field in piiFields) {
      if (redacted.containsKey(field)) {
        redacted[field] = '[REDACTED]';
      }
    }
    
    return redacted;
  }
  
  /// Log error with context but without PII
  static void logError({
    required String context,
    required dynamic error,
    StackTrace? stackTrace,
  }) {
    if (kDebugMode) {
      debugPrint('❌ [$context] Error: $error');
      if (stackTrace != null) {
        debugPrint('Stack trace: $stackTrace');
      }
    } else {
      // In production, log to error tracking service (Sentry, Firebase Crashlytics)
      // with PII redaction
      debugPrint('❌ [$context] Error occurred');
    }
  }
}
