import 'package:flutter/foundation.dart';
import '../models/dashboard_model.dart';
import '../models/medication_model.dart';
import '../services/medication_service.dart';
import '../services/medication_socket_service.dart';
import '../services/offline_sync_service.dart';

/// Provider for medication state management
/// Handles dashboard data, real-time updates, and offline sync
class MedicationProvider with ChangeNotifier {
  final MedicationService _medicationService = MedicationService();
  final MedicationSocketService _socketService = MedicationSocketService();
  final OfflineSyncService _syncService = OfflineSyncService();

  PatientDashboardModel? _patientDashboard;
  CaregiverDashboardModel? _caregiverDashboard;
  List<MedicationModel> _medications = [];
  bool _isLoading = false;
  String? _error;
  int _pendingLogsCount = 0;

  // Getters
  PatientDashboardModel? get patientDashboard => _patientDashboard;
  CaregiverDashboardModel? get caregiverDashboard => _caregiverDashboard;
  List<MedicationModel> get medications => _medications;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isSocketConnected => _socketService.isConnected;
  int get pendingLogsCount => _pendingLogsCount;
  bool get hasPendingLogs => _pendingLogsCount > 0;

  /// Initialize socket connection and listeners
  Future<void> initializeSocket() async {
    try {
      await _socketService.connect();
      
      // Listen for status updates (for caregivers)
      _socketService.statusUpdates.listen((data) {
        _handleStatusUpdate(data);
      });

      // Listen for missed alerts (for caregivers)
      _socketService.missedAlerts.listen((data) {
        _handleMissedAlert(data);
      });
    } catch (e) {
      print('Failed to initialize socket: $e');
    }
  }

  /// Load patient dashboard
  Future<void> loadPatientDashboard(String patientProfileId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _patientDashboard = await _medicationService.getPatientDashboard(patientProfileId);
      _error = null;
    } catch (e) {
      _error = e.toString();
      print('Error loading patient dashboard: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load caregiver dashboard
  Future<void> loadCaregiverDashboard() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _caregiverDashboard = await _medicationService.getCaregiverDashboard();
      _error = null;
    } catch (e) {
      _error = e.toString();
      print('Error loading caregiver dashboard: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load medications for a patient
  Future<void> loadMedications(String patientProfileId) async {
    try {
      _medications = await _medicationService.getMedications(patientProfileId);
      notifyListeners();
    } catch (e) {
      print('Error loading medications: $e');
    }
  }

  /// Mark medication as completed
  Future<void> markAsCompleted(String scheduleId, {String? notes}) async {
    try {
      // Try to log to server
      await _medicationService.logScheduleStatus(scheduleId, {
        'status': 'completed',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      // Emit to WebSocket for real-time update
      _socketService.markMedicationCompleted(scheduleId, notes: notes);

      // Update local state
      _updateScheduleStatus(scheduleId, 'completed');
    } catch (e) {
      print('Failed to mark as completed, saving offline: $e');
      
      // Save to offline queue
      await _syncService.savePendingLog({
        'scheduleId': scheduleId,
        'status': 'completed',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      // Update local state anyway
      _updateScheduleStatus(scheduleId, 'completed');
      
      // Update pending count
      await _updatePendingLogsCount();
    }
  }

  /// Mark medication as skipped
  Future<void> markAsSkipped(String scheduleId, {String? notes}) async {
    try {
      // Try to log to server
      await _medicationService.logScheduleStatus(scheduleId, {
        'status': 'skipped',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      // Emit to WebSocket
      _socketService.markMedicationSkipped(scheduleId, notes: notes);

      // Update local state
      _updateScheduleStatus(scheduleId, 'skipped');
    } catch (e) {
      print('Failed to mark as skipped, saving offline: $e');
      
      // Save to offline queue
      await _syncService.savePendingLog({
        'scheduleId': scheduleId,
        'status': 'skipped',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      // Update local state anyway
      _updateScheduleStatus(scheduleId, 'skipped');
      
      // Update pending count
      await _updatePendingLogsCount();
    }
  }

  /// Sync pending logs when online
  Future<void> syncPendingLogs() async {
    try {
      final result = await _syncService.syncPendingLogs();
      print('Sync result: ${result.message}');
      
      await _updatePendingLogsCount();
      notifyListeners();
    } catch (e) {
      print('Sync failed: $e');
    }
  }

  /// Update pending logs count
  Future<void> _updatePendingLogsCount() async {
    _pendingLogsCount = await _syncService.getPendingLogsCount();
    notifyListeners();
  }

  /// Update schedule status in local state
  void _updateScheduleStatus(String scheduleId, String status) {
    if (_patientDashboard != null) {
      // Update in schedule list
      final scheduleIndex = _patientDashboard!.schedule
          .indexWhere((s) => s.id == scheduleId);
      
      if (scheduleIndex != -1) {
        // Create new list with updated item
        final updatedSchedule = List<ScheduleItem>.from(_patientDashboard!.schedule);
        // Note: ScheduleItem is immutable, so we'd need to recreate it
        // For now, just notify listeners to refresh
      }

      // Update next dose if it matches
      if (_patientDashboard!.nextDose?.id == scheduleId) {
        // Next dose status updated
      }
    }

    notifyListeners();
  }

  /// Handle real-time status update from WebSocket
  void _handleStatusUpdate(Map<String, dynamic> data) {
    print('📡 Status update received: $data');
    
    final scheduleId = data['scheduleId'] as String?;
    final status = data['status'] as String?;
    
    if (scheduleId != null && status != null) {
      _updateScheduleStatus(scheduleId, status);
    }
  }

  /// Handle missed medication alert from WebSocket
  void _handleMissedAlert(Map<String, dynamic> data) {
    print('⚠️ Missed alert received: $data');
    // This can trigger a notification or UI update
    notifyListeners();
  }

  /// Refresh dashboard data
  Future<void> refresh(String? patientProfileId, {bool isCaregiver = false}) async {
    if (isCaregiver) {
      await loadCaregiverDashboard();
    } else if (patientProfileId != null) {
      await loadPatientDashboard(patientProfileId);
    }
  }

  @override
  void dispose() {
    _socketService.dispose();
    super.dispose();
  }
}
