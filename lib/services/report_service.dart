import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'api/api_client.dart';
import '../core/config/env_config.dart';
import 'storage/secure_storage.dart';

/// Service for generating and downloading medication adherence reports
class ReportService {
  final ApiClient _client = ApiClient();
  final SecureStorage _storage = SecureStorage();

  /// Generate adherence report and download as Excel file
  /// Returns the local file path where the report is saved
  Future<String> generateAdherenceReport({
    required String patientProfileId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final token = await _storage.getToken();
      if (token == null) {
        throw Exception('No authentication token');
      }

      final url = Uri.parse('${EnvConfig.baseUrl}/medications/report/generate');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'patientProfileId': patientProfileId,
          'startDate': _formatDate(startDate),
          'endDate': _formatDate(endDate),
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to generate report: ${response.statusCode}');
      }

      // Save file to local storage
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'laporan-kepatuhan-$patientProfileId-$timestamp.xlsx';
      final filePath = '${directory.path}/$fileName';
      
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      return filePath;
    } catch (e) {
      print('❌ Error generating report: $e');
      rethrow;
    }
  }

  /// Get medication stock alerts for a patient
  Future<List<StockAlert>> getStockAlerts(String patientProfileId) async {
    final response = await _client.get(
      '/medications/stock-alerts/$patientProfileId',
      requiresAuth: true,
    );

    final data = response['data'] as List;
    return data.map((e) => StockAlert.fromJson(e)).toList();
  }

  /// Format date to YYYY-MM-DD
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

/// Stock alert model
class StockAlert {
  final String medicationId;
  final String medicationName;
  final String dosage;
  final int daysRemaining;
  final DateTime endDate;
  final String message;

  StockAlert({
    required this.medicationId,
    required this.medicationName,
    required this.dosage,
    required this.daysRemaining,
    required this.endDate,
    required this.message,
  });

  factory StockAlert.fromJson(Map<String, dynamic> json) {
    return StockAlert(
      medicationId: json['medicationId'] ?? '',
      medicationName: json['medicationName'] ?? '',
      dosage: json['dosage'] ?? '',
      daysRemaining: json['daysRemaining'] ?? 0,
      endDate: DateTime.parse(json['endDate']),
      message: json['message'] ?? '',
    );
  }

  /// Check if alert is critical (3 days or less)
  bool get isCritical => daysRemaining <= 3;

  /// Check if alert is warning (4-5 days)
  bool get isWarning => daysRemaining > 3 && daysRemaining <= 5;
}
