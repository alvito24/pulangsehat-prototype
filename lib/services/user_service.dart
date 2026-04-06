import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/api/api_client.dart';
import '../models/patient_health_status.dart';
import '../models/user.dart';

class UserService {
  final ApiClient _client = ApiClient();

  /// Get current user profile
  Future<User> getProfile() async {
    try {
      final response = await _client.get('/users/profile', requiresAuth: true);
      return User.fromApiJson(response['data']);
    } catch (e) {
      throw Exception('Failed to load profile: $e');
    }
  }

  /// Update current user profile
  Future<User> updateProfile({
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) {
        body['name'] = name;
      }
      if (phoneNumber != null) {
        body['phoneNumber'] = phoneNumber;
      }
      if (dateOfBirth != null) {
        body['dateOfBirth'] = dateOfBirth.toIso8601String();
      }

      final response = await _client.put(
        '/users/profile',
        body: body,
        requiresAuth: true,
      );
      return User.fromApiJson(response['data']);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Update user role during onboarding
  Future<bool> updateRole(String role) async {
    try {
      final response = await _client.put(
        '/users/role',
        body: {'role': role},
        requiresAuth: true,
      );
      return response['status'] == true;
    } catch (e) {
      throw Exception('Failed to update role: $e');
    }
  }

  /// Upload profile image
  Future<String> uploadProfileImage(String imagePath) async {
    try {
      debugPrint(
        '[UserService] uploadProfileImage called with path: $imagePath',
      );

      // Verify file exists before upload
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('File does not exist at path: $imagePath');
      }

      debugPrint(
        '[UserService] File exists, size: ${await file.length()} bytes',
      );

      final response = await _client.uploadFile(
        '/users/profile/image',
        imagePath,
        fieldName: 'image',
        requiresAuth: true,
      );

      debugPrint('[UserService] Upload response: $response');

      if (response['data'] == null) {
        throw Exception('Response data is null');
      }

      if (response['data']['profileImage'] == null) {
        throw Exception('profileImage field is null in response');
      }

      final profileImagePath = response['data']['profileImage'] as String;
      debugPrint(
        '[UserService] Profile image uploaded successfully: $profileImagePath',
      );

      return profileImagePath;
    } catch (e) {
      debugPrint('[UserService] Upload error: $e');
      throw Exception('Failed to upload profile image: $e');
    }
  }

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

  /// Get patient compliance data for caregiver dashboard
  Future<Map<String, dynamic>> getPatientCompliance(
    String patientProfileId,
  ) async {
    try {
      final response = await _client.get(
        '/medications/dashboard/patient/$patientProfileId',
      );
      final data = response['data'];

      if (data == null) return {};

      final schedule = data['schedule'] as List? ?? [];

      // Calculate compliance statistics
      int completed = 0;
      int missed = 0;
      int skipped = 0;
      int pending = 0;

      for (final item in schedule) {
        final status = item['todayStatus'] as String? ?? 'pending';
        switch (status) {
          case 'completed':
            completed++;
            break;
          case 'missed':
            missed++;
            break;
          case 'skipped':
            skipped++;
            break;
          default:
            pending++;
        }
      }

      final total = completed + missed + skipped + pending;
      final compliancePercentage = total > 0
          ? ((completed / total) * 100).round()
          : 0;

      return {
        'completed': completed,
        'missed': missed,
        'skipped': skipped,
        'pending': pending,
        'total': total,
        'compliancePercentage': compliancePercentage,
      };
    } catch (e) {
      debugPrint('Failed to load patient compliance: $e');
      return {};
    }
  }

  /// Get batch compliance data for all caregiver patients (optimized)
  Future<Map<String, Map<String, dynamic>>> getBatchPatientsCompliance() async {
    try {
      final response = await _client.get(
        '/medications/dashboard/caregiver/patients-compliance',
      );
      final data = response['data'] as Map<String, dynamic>? ?? {};

      return data.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value)),
      );
    } catch (e) {
      debugPrint('Failed to load batch patients compliance: $e');
      return {};
    }
  }

  /// Get health status for a specific patient
  Future<PatientHealthStatus> getPatientHealthStatus(
    String patientUserId,
  ) async {
    try {
      final response = await _client.get(
        '/users/patients/$patientUserId/health-status',
      );
      return PatientHealthStatus.fromJson(response['data']);
    } catch (e) {
      throw Exception('Failed to load patient health status: $e');
    }
  }

  /// Get medical report for a specific patient
  Future<Map<String, dynamic>> getMedicalReport(
    String patientUserId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      debugPrint(
        '[UserService] getMedicalReport called with patientUserId: $patientUserId',
      );
      debugPrint('[UserService] patientUserId length: ${patientUserId.length}');
      debugPrint(
        '[UserService] patientUserId isEmpty: ${patientUserId.isEmpty}',
      );
      debugPrint('[UserService] startDate: $startDate, endDate: $endDate');

      // Validate patientUserId
      if (patientUserId.trim().isEmpty) {
        throw Exception('Patient User ID is required');
      }

      // Build query parameters
      final queryParams = <String, String>{};
      if (startDate != null) {
        queryParams['startDate'] = startDate.toIso8601String().split('T')[0];
      }
      if (endDate != null) {
        queryParams['endDate'] = endDate.toIso8601String().split('T')[0];
      }

      final uri = Uri.parse(
        '/users/patients/$patientUserId/medical-report',
      ).replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

      final response = await _client.get(uri.toString());
      return response['data'] ?? response;
    } catch (e) {
      debugPrint('[UserService] getMedicalReport error: $e');
      throw Exception('Failed to load medical report: $e');
    }
  }

  /// Connect to a patient using pairing code
  Future<Map<String, dynamic>> connectPatient(String pairingCode) async {
    try {
      final response = await _client.post(
        '/users/connect-patient',
        body: {'pairingCode': pairingCode},
        requiresAuth: true,
      );
      return response['data'];
    } catch (e) {
      throw Exception('Failed to connect patient: $e');
    }
  }

  /// Generate pairing code for caregiver (to be used by patient)
  Future<Map<String, dynamic>> generateCaregiverPairingCode() async {
    try {
      final response = await _client.post(
        '/users/generate-caregiver-code',
        requiresAuth: true,
      );
      return response['data'];
    } catch (e) {
      throw Exception('Failed to generate pairing code: $e');
    }
  }

  /// Connect patient to caregiver using pairing code (called by PATIENT)
  Future<Map<String, dynamic>> connectToCaregiver(String pairingCode) async {
    try {
      final response = await _client.post(
        '/users/connect-patient',
        body: {'pairingCode': pairingCode},
        requiresAuth: true,
      );
      return response['data'];
    } catch (e) {
      throw Exception('Failed to connect to caregiver: $e');
    }
  }
}
