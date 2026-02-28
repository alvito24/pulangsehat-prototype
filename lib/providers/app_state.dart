import 'package:flutter/material.dart';
import '../models/user.dart';

/// AppState — Legacy local state provider.
///
/// ⚠️ DEPRECATION NOTICE:
/// This provider was used in the prototype phase for mock/local data.
/// The following real providers should be used instead:
///
///   - [AuthProvider]           — Login, register, logout, profile
///   - [ConsultationProvider]   — AI chatbot via WebSocket
///   - [ArticleProvider]        — Health articles via API
///   - MedicationService        — Medication CRUD via API
///   - NotificationService      — Real-time reminders via WebSocket
///
/// AppState is kept for backward compatibility with screens that still
/// reference it, but all mock data methods have been removed.
/// TODO: Migrate remaining screens (chat_screen.dart, role_selection_screen.dart)
///       to use real providers, then delete this file.
class AppState extends ChangeNotifier {
  User? _currentUser;
  bool _isLoggedIn = false;

  // Getters
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _isLoggedIn;
  bool get isPatient => _currentUser?.role == UserRole.patient;
  bool get isCaregiver => _currentUser?.role == UserRole.caregiver;

  /// Update the current user from an external source (e.g. AuthProvider).
  void updateUser(User user) {
    _currentUser = user;
    _isLoggedIn = true;
    notifyListeners();
  }

  void setUserRole(UserRole role) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(role: role);
      notifyListeners();
    }
  }

  void logout() {
    _currentUser = null;
    _isLoggedIn = false;
    notifyListeners();
  }
}
