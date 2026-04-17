import 'api/api_client.dart';

class FamilySyncService {
  final ApiClient _client = ApiClient();

  /// Get connected family members and sync settings
  Future<Map<String, dynamic>> getConnectedFamily() async {
    final response = await _client.get(
      '/users/family/connected',
      requiresAuth: true,
    );
    return response['data'];
  }

  /// Disconnect a family member
  Future<bool> disconnectFamily(String caregiverId) async {
    try {
      await _client.delete(
        '/users/family/connected/$caregiverId',
        requiresAuth: true,
      );
      return true;
    } catch (e) {
      print('Error disconnecting family: $e');
      return false;
    }
  }

  /// Update sync settings
  Future<bool> updateSyncSettings(bool isLocation, bool isHealthAlerts) async {
    try {
      await _client.patch(
        '/users/family/settings',
        body: {
          'isLocationSharing': isLocation,
          'isHealthAlerts': isHealthAlerts,
        },
        requiresAuth: true,
      );
      return true;
    } catch (e) {
      print('Error updating family settings: $e');
      return false;
    }
  }
}

class FamilyMemberModel {
  final String id;
  final String caregiverId;
  final String name;
  final String? relation;
  final String? avatarUrl;
  final String syncStatus;
  final String? lastSyncAt;
  final int? heartRate;

  FamilyMemberModel({
    required this.id,
    required this.caregiverId,
    required this.name,
    this.relation,
    this.avatarUrl,
    required this.syncStatus,
    this.lastSyncAt,
    this.heartRate,
  });

  factory FamilyMemberModel.fromJson(Map<String, dynamic> json) {
    return FamilyMemberModel(
      id: json['id'] ?? '',
      caregiverId: json['caregiverId'] ?? '',
      name: json['name'] ?? '',
      relation: json['relation'],
      avatarUrl: json['avatarUrl'],
      syncStatus: json['syncStatus'] ?? 'OFFLINE',
      lastSyncAt: json['lastSyncAt'],
      heartRate: json['heartRate'],
    );
  }
}
