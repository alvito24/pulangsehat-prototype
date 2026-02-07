import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();
  
  static const _keyToken = 'access_token';
  static const _keyUserId = 'user_id';
  static const _keyUserEmail = 'user_email';
  static const _keyUserName = 'user_name';
  static const _keyUserRole = 'user_role';

  /// Save authentication token
  Future<void> saveToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  /// Get authentication token
  Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  /// Get user ID
  Future<String?> getUserId() async {
    return await _storage.read(key: _keyUserId);
  }

  /// Get user email
  Future<String?> getUserEmail() async {
    return await _storage.read(key: _keyUserEmail);
  }

  /// Get user name
  Future<String?> getUserName() async {
    return await _storage.read(key: _keyUserName);
  }

  /// Get user role
  Future<String?> getUserRole() async {
    return await _storage.read(key: _keyUserRole);
  }

  /// Get patient profile ID
  Future<String?> getPatientProfileId() async {
    final id = await _storage.read(key: 'patient_profile_id');
    print("SecureStorage: Retrieved patient_profile_id: $id");
    return id;
  }

  /// Save user data
  Future<void> saveUserData({
    required String userId,
    required String email,
    String? userName,
    String? userRole,
    String? patientProfileId,
  }) async {
    await _storage.write(key: _keyUserId, value: userId);
    await _storage.write(key: _keyUserEmail, value: email);
    if (userName != null) {
      await _storage.write(key: _keyUserName, value: userName);
    }
    if (userRole != null) {
      await _storage.write(key: _keyUserRole, value: userRole);
    }
    if (patientProfileId != null) {
      print("SecureStorage: Saving patient_profile_id: $patientProfileId");
      await _storage.write(key: 'patient_profile_id', value: patientProfileId);
    } else {
      print("SecureStorage: NO patient_profile_id to save");
      await _storage.delete(key: 'patient_profile_id');
    }
  }

  /// Check if user is logged in (has token)
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Clear all stored data (logout)
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
