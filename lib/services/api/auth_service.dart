import 'api_client.dart';
import 'api_exceptions.dart';
import '../../models/auth_response.dart';
import '../storage/secure_storage.dart';

class AuthService {
  final ApiClient _apiClient = ApiClient();
  final SecureStorage _storage = SecureStorage();

  /// Register a new user
  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
    String? dateOfBirth,
    String role = 'patient',
    String? address,
    String? gender,
  }) async {
    try {
      final response = await _apiClient.post(
        '/auth/register',
        body: {
          'name': name,
          'email': email,
          'password': password,
          if (phoneNumber != null) 'phoneNumber': phoneNumber,
          if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
          'role': role,
          if (address != null) 'address': address,
          if (gender != null) 'gender': gender,
        },
        requiresAuth: false,
      );

      return AuthResponse.fromJson(response['data']);
    } catch (e) {
      rethrow;
    }
  }

  /// Login user
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.post(
        '/auth/login',
        body: {'email': email, 'password': password},
        requiresAuth: false,
      );

      return AuthResponse.fromJson(response['data']);
    } catch (e) {
      rethrow;
    }
  }

  /// Verify current token validity
  Future<bool> verifyToken() async {
    try {
      final token = await _storage.getToken();
      if (token == null) return false;

      await _apiClient.get('/auth/verify', requiresAuth: true);
      return true;
    } on UnauthorizedException {
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Logout user
  Future<void> logout() async {
    await _storage.clearAll();
  }

  /// Refresh access token using a refresh token
  /// IMPORTANT: Backend requires both refreshToken AND userId
  Future<AuthResponse> refreshToken(String refreshToken, String userId) async {
    try {
      final response = await _apiClient.post(
        '/auth/refresh',
        body: {
          'refreshToken': refreshToken,
          'userId': userId,         // ← WAJIB! Backend reject tanpa ini
        },
        requiresAuth: false,
      );

      return AuthResponse.fromJson(response['data']);
    } catch (e) {
      rethrow;
    }
  }
}
