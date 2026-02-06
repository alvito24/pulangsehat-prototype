import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/auth_response.dart';
import '../services/api/auth_service.dart';
import '../services/api/api_exceptions.dart';
import '../services/storage/secure_storage.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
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
        // Could optionally verify token with API here
        final userId = await _storage.getUserId();
        final email = await _storage.getUserEmail();
        final token = await _storage.getToken();
        final userName = await _storage.getUserName();
        final patientProfileId = await _storage.getPatientProfileId();
        
        if (userId != null && email != null) {
          _currentUser = User(
            id: userId,
            name: userName ?? '', // Populate name from storage
            email: email,
            role: UserRole.patient, // Default, will be updated
            accessToken: token,
            patientProfileId: patientProfileId,
          );
          _status = AuthStatus.authenticated;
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
  Future<bool> login({
    required String email,
    required String password,
  }) async {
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
    print("AuthProvider: Handling auth success for user: ${response.user.email}");
    print("AuthProvider: Patient Profile ID from API: ${response.user.patientProfileId}");
    
    _currentUser = response.user.copyWith(accessToken: response.accessToken);
    
    // Save token and user data
    await _storage.saveToken(response.accessToken);
    await _storage.saveUserData(
      userId: response.user.id,
      email: response.user.email,
      userName: response.user.name,
      patientProfileId: response.user.patientProfileId,
    );

    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
