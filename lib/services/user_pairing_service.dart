import 'api/api_client.dart';

/// Service for patient-caregiver pairing functionality
class UserPairingService {
  final ApiClient _client = ApiClient();

  /// Generate pairing code (Caregiver)
  /// Returns a 6-digit code that expires in specified minutes
  Future<PairingCodeResponse> generateCaregiverCode({int expiresInMinutes = 15}) async {
    final response = await _client.post(
      '/users/generate-caregiver-code',
      body: {'expiresInMinutes': expiresInMinutes},
      requiresAuth: true,
    );
    
    return PairingCodeResponse.fromJson(response['data']);
  }

  /// Connect patient to caregiver using pairing code (Patient)
  Future<ConnectionResponse> connectPatient(String pairingCode) async {
    final response = await _client.post(
      '/users/connect-patient',
      body: {'pairingCode': pairingCode},
      requiresAuth: true,
    );
    
    return ConnectionResponse.fromJson(response['data']);
  }

  // ==========================================
  // PATIENT -> CAREGIVER PAIRING
  // ==========================================

  /// Generate or get existing pairing code (Patient)
  Future<PairingCodeResponse> getOrGenerateCode() async {
    final response = await _client.get(
      '/users/pairing/generate-or-get',
      requiresAuth: true,
    );
    
    return PairingCodeResponse.fromJson(response['data']);
  }

  /// Force generate new pairing code (Patient)
  Future<PairingCodeResponse> regenerateCode() async {
    final response = await _client.post(
      '/users/pairing/regenerate',
      requiresAuth: true,
    );
    
    return PairingCodeResponse.fromJson(response['data']);
  }

  /// Connect caregiver to patient using code (Caregiver)
  Future<ConnectionResponse> connectCaregiver(String pairingCode) async {
    final response = await _client.post(
      '/users/pairing/connect',
      body: {'pairingCode': pairingCode},
      requiresAuth: true,
    );
    
    return ConnectionResponse.fromJson(response['data']);
  }

  /// Get list of connected patients (Caregiver)
  Future<List<ConnectedPatient>> getConnectedPatients() async {
    final response = await _client.get(
      '/users/connected-patients',
      requiresAuth: true,
    );
    
    final data = response['data'] as List;
    return data.map((e) => ConnectedPatient.fromJson(e)).toList();
  }

  /// Get connected caregiver info (Patient)
  Future<ConnectedCaregiver?> getConnectedCaregiver() async {
    try {
      final response = await _client.get(
        '/users/connected-caregiver',
        requiresAuth: true,
      );
      
      if (response['data'] == null) return null;
      return ConnectedCaregiver.fromJson(response['data']);
    } catch (e) {
      return null;
    }
  }

  /// Disconnect from caregiver (Patient)
  Future<void> disconnectFromCaregiver() async {
    await _client.post(
      '/users/disconnect-caregiver',
      requiresAuth: true,
    );
  }

  /// Remove patient connection (Caregiver)
  Future<void> removePatientConnection(String patientId) async {
    await _client.post(
      '/users/remove-patient',
      body: {'patientId': patientId},
      requiresAuth: true,
    );
  }
}

/// Pairing code response model
class PairingCodeResponse {
  final String pairingCode;
  final DateTime expiresAt;

  PairingCodeResponse({
    required this.pairingCode,
    required this.expiresAt,
  });

  factory PairingCodeResponse.fromJson(Map<String, dynamic> json) {
    return PairingCodeResponse(
      pairingCode: json['pairingCode'] ?? '',
      expiresAt: DateTime.parse(json['expiresAt']),
    );
  }

  /// Check if code is expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Get remaining time in minutes
  int get remainingMinutes {
    final diff = expiresAt.difference(DateTime.now());
    return diff.inMinutes;
  }
}

/// Connection response model
class ConnectionResponse {
  final String caregiverId;
  final String caregiverName;
  final DateTime connectedAt;

  ConnectionResponse({
    required this.caregiverId,
    required this.caregiverName,
    required this.connectedAt,
  });

  factory ConnectionResponse.fromJson(Map<String, dynamic> json) {
    return ConnectionResponse(
      caregiverId: json['caregiverId'] ?? '',
      caregiverName: json['caregiverName'] ?? '',
      connectedAt: DateTime.parse(json['connectedAt']),
    );
  }
}

/// Connected patient model (for caregiver view)
class ConnectedPatient {
  final String id;
  final String name;
  final String? phoneNumber;
  final DateTime? dateOfBirth;
  final DateTime connectedAt;

  ConnectedPatient({
    required this.id,
    required this.name,
    this.phoneNumber,
    this.dateOfBirth,
    required this.connectedAt,
  });

  factory ConnectedPatient.fromJson(Map<String, dynamic> json) {
    return ConnectedPatient(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'],
      dateOfBirth: json['dateOfBirth'] != null 
          ? DateTime.parse(json['dateOfBirth']) 
          : null,
      connectedAt: DateTime.parse(json['connectedAt']),
    );
  }
}

/// Connected caregiver model (for patient view)
class ConnectedCaregiver {
  final String id;
  final String name;
  final String? phoneNumber;
  final DateTime connectedAt;

  ConnectedCaregiver({
    required this.id,
    required this.name,
    this.phoneNumber,
    required this.connectedAt,
  });

  factory ConnectedCaregiver.fromJson(Map<String, dynamic> json) {
    return ConnectedCaregiver(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'],
      connectedAt: DateTime.parse(json['connectedAt']),
    );
  }
}
