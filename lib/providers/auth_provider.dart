import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/auth_response.dart';
import '../services/api/auth_service.dart';
import '../services/api/api_exceptions.dart';
import '../services/storage/secure_storage.dart';
import '../services/user_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final SecureStorage _storage = SecureStorage();

  AuthStatus _status = AuthStatus.initial;
  User? _currentUser;
  String? _errorMessage;

  AuthStatus get status => _status;
  User? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _status == AuthStatus.loading;

  /// Check if user is logged in on app start
  Future<void> checkAuthStatus() async {
    try {
      final isLoggedIn = await _storage.isLoggedIn();

      if (isLoggedIn) {
        final token = await _storage.getToken();

        if (token != null) {
          // Fetch full profile from API
          try {
            final user = await _userService.getProfile();
            _currentUser = user.copyWith(accessToken: token);
            _status = AuthStatus.authenticated;

            // Update storage with latest data including role
            await _storage.saveUserData(
              userId: user.id,
              email: user.email,
              userName: user.name,
              userRole: user.role.name,
              patientProfileId: user.patientProfileId,
            );
          } catch (e) {
            // If API call fails, fall back to stored data
            debugPrint(
              'Failed to fetch profile from API, using stored data: $e',
            );
            final userId = await _storage.getUserId();
            final email = await _storage.getUserEmail();
            final userName = await _storage.getUserName();
            final userRole = await _storage.getUserRole();
            final patientProfileId = await _storage.getPatientProfileId();

            if (userId != null && email != null) {
              // Parse role from storage
              UserRole role = UserRole.patient; // Default
              if (userRole != null) {
                if (userRole.toLowerCase() == 'caregiver') {
                  role = UserRole.caregiver;
                } else if (userRole.toLowerCase() == 'patient') {
                  role = UserRole.patient;
                }
              }

              _currentUser = User(
                id: userId,
                name: userName ?? '',
                email: email,
                role: role,
                accessToken: token,
                patientProfileId: patientProfileId,
              );
              _status = AuthStatus.authenticated;
            } else {
              _status = AuthStatus.unauthenticated;
            }
          }
        } else {
          _status = AuthStatus.unauthenticated;
        }
      } else {
        _status = AuthStatus.unauthenticated;
      }
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  /// Register new user
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
    DateTime? dateOfBirth,
    required UserRole role,
    String? address,
    String? gender,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.register(
        name: name,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth?.toIso8601String().split('T')[0],
        role: role.name,
        address: address,
        gender: gender,
      );

      await _handleAuthSuccess(response);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  /// Login user
  Future<bool> login({required String email, required String password}) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.login(
        email: email,
        password: password,
      );

      await _handleAuthSuccess(response);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  /// Logout user
  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    notifyListeners();
  }

  /// Handle successful authentication
  Future<void> _handleAuthSuccess(AuthResponse response) async {
    _currentUser = response.user.copyWith(accessToken: response.accessToken);

    // Save tokens and user data
    await _storage.saveToken(response.accessToken);
    if (response.refreshToken != null) {
      await _storage.saveRefreshToken(response.refreshToken!);
    }
    await _storage.saveUserData(
      userId: response.user.id,
      email: response.user.email,
      userName: response.user.name,
      userRole: response.user.role.name,
      patientProfileId: response.user.patientProfileId,
    );

    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Refresh access token using stored refresh token.
  /// Returns true if refresh was successful, false if user needs to re-login.
  Future<bool> refreshAccessToken() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      final userId = await _storage.getUserId(); // ← wajib kirim ke backend

      if (refreshToken == null || userId == null) {
        debugPrint('AuthProvider: No refresh token or userId available');
        return false;
      }

      final response = await _authService.refreshToken(refreshToken, userId);

      // Save new tokens
      await _storage.saveToken(response.accessToken);
      if (response.refreshToken != null) {
        await _storage.saveRefreshToken(response.refreshToken!);
      }

      // Update current user with new access token
      if (_currentUser != null) {
        _currentUser = _currentUser!.copyWith(
          accessToken: response.accessToken,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      debugPrint('AuthProvider: Token refresh failed: $e');
      return false;
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Refresh user profile from API
  Future<void> refreshProfile() async {
    try {
      final user = await _userService.getProfile();
      _currentUser = user.copyWith(accessToken: _currentUser?.accessToken);

      // Update storage including role
      await _storage.saveUserData(
        userId: user.id,
        email: user.email,
        userName: user.name,
        userRole: user.role.name,
        patientProfileId: user.patientProfileId,
      );

      notifyListeners();
    } catch (e) {
      debugPrint('Failed to refresh profile: $e');
      // Don't throw error, just log it
    }
  }

  /// Update user profile
  Future<bool> updateProfile({
    String? name,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    try {
      final updatedUser = await _userService.updateProfile(
        name: name,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
      );

      _currentUser = updatedUser.copyWith(
        accessToken: _currentUser?.accessToken,
      );

      // Update storage including role
      await _storage.saveUserData(
        userId: updatedUser.id,
        email: updatedUser.email,
        userName: updatedUser.name,
        userRole: updatedUser.role.name,
        patientProfileId: updatedUser.patientProfileId,
      );

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Failed to update profile: $e');
      return false;
    }
  }

  /// Upload profile image
  Future<bool> uploadProfileImage(String imagePath) async {
    try {
      await _userService.uploadProfileImage(imagePath);
      // Refresh profile to get updated image URL
      await refreshProfile();
      return true;
    } catch (e) {
      debugPrint('Failed to upload profile image: $e');
      return false;
    }
  }
}
