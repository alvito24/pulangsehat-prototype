import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/user.dart';

/// Global utility functions for authentication and user information
class AuthUtils {
  /// Get the currently logged-in user
  /// Returns null if no user is logged in
  static User? getCurrentUser(BuildContext context, {bool listen = false}) {
    try {
      final authProvider = listen 
          ? context.watch<AuthProvider>()
          : context.read<AuthProvider>();
      return authProvider.currentUser;
    } catch (e) {
      debugPrint('[AuthUtils] Error getting current user: $e');
      return null;
    }
  }

  /// Get the current user's ID
  /// Returns null if no user is logged in
  static String? getCurrentUserId(BuildContext context) {
    return getCurrentUser(context)?.id;
  }

  /// Get the current user's role
  /// Returns null if no user is logged in
  static UserRole? getCurrentUserRole(BuildContext context) {
    return getCurrentUser(context)?.role;
  }

  /// Check if current user is a caregiver
  static bool isCaregiver(BuildContext context) {
    return getCurrentUserRole(context) == UserRole.caregiver;
  }

  /// Check if current user is a patient
  static bool isPatient(BuildContext context) {
    return getCurrentUserRole(context) == UserRole.patient;
  }

  /// Check if user is authenticated
  static bool isAuthenticated(BuildContext context) {
    try {
      final authProvider = context.read<AuthProvider>();
      return authProvider.isAuthenticated;
    } catch (e) {
      debugPrint('[AuthUtils] Error checking authentication: $e');
      return false;
    }
  }

  /// Refresh user profile from API
  /// This ensures we have the latest user data
  static Future<void> refreshUserProfile(BuildContext context) async {
    try {
      final authProvider = context.read<AuthProvider>();
      await authProvider.refreshProfile();
    } catch (e) {
      debugPrint('[AuthUtils] Error refreshing profile: $e');
    }
  }

  /// Get current user with automatic refresh if needed
  /// This is useful when you need to ensure user data is up-to-date
  static Future<User?> getCurrentUserWithRefresh(BuildContext context) async {
    try {
      final authProvider = context.read<AuthProvider>();
      
      // If no user or user data seems incomplete, refresh
      if (authProvider.currentUser == null) {
        await authProvider.refreshProfile();
      }
      
      return authProvider.currentUser;
    } catch (e) {
      debugPrint('[AuthUtils] Error getting user with refresh: $e');
      return null;
    }
  }

  /// Require user to be authenticated
  /// Throws an exception if user is not logged in
  static User requireUser(BuildContext context) {
    final user = getCurrentUser(context);
    if (user == null) {
      throw Exception('User not authenticated');
    }
    return user;
  }

  /// Require user to be a caregiver
  /// Throws an exception if user is not a caregiver
  static User requireCaregiver(BuildContext context) {
    final user = requireUser(context);
    if (user.role != UserRole.caregiver) {
      throw Exception('User is not a caregiver');
    }
    return user;
  }

  /// Require user to be a patient
  /// Throws an exception if user is not a patient
  static User requirePatient(BuildContext context) {
    final user = requireUser(context);
    if (user.role != UserRole.patient) {
      throw Exception('User is not a patient');
    }
    return user;
  }
}
