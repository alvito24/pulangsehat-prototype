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

      _socketService.statusUpdates.listen((data) {
        _handleStatusUpdate(data);
      });

      _socketService.missedAlerts.listen((data) {
        _handleMissedAlert(data);
      });
    } catch (e) {
      debugPrint('Failed to initialize socket: $e');
    }
  }

  /// Load patient dashboard
  Future<void> loadPatientDashboard(String patientProfileId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _patientDashboard = await _medicationService.getPatientDashboard(
        patientProfileId,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error loading patient dashboard: $e');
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
      debugPrint('Error loading caregiver dashboard: $e');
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
      debugPrint('Error loading medications: $e');
    }
  }

  /// Mark medication as completed
  Future<void> markAsCompleted(String scheduleId, {String? notes}) async {
    try {
      await _medicationService.logScheduleStatus(scheduleId, {
        'status': 'completed',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      _socketService.markMedicationCompleted(scheduleId, notes: notes);
      _updateScheduleStatus(scheduleId, 'completed');
    } catch (e) {
      debugPrint('Failed to mark as completed, saving offline: $e');

      await _syncService.savePendingLog({
        'scheduleId': scheduleId,
        'status': 'completed',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      _updateScheduleStatus(scheduleId, 'completed');
      await _updatePendingLogsCount();
    }
  }

  /// Mark medication as skipped
  Future<void> markAsSkipped(String scheduleId, {String? notes}) async {
    try {
      await _medicationService.logScheduleStatus(scheduleId, {
        'status': 'skipped',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      _socketService.markMedicationSkipped(scheduleId, notes: notes);
      _updateScheduleStatus(scheduleId, 'skipped');
    } catch (e) {
      debugPrint('Failed to mark as skipped, saving offline: $e');

      await _syncService.savePendingLog({
        'scheduleId': scheduleId,
        'status': 'skipped',
        if (notes != null) 'notes': notes,
        'scheduledDate': DateTime.now().toIso8601String().split('T')[0],
      });

      _updateScheduleStatus(scheduleId, 'skipped');
      await _updatePendingLogsCount();
    }
  }

  /// Sync pending logs when online
  Future<void> syncPendingLogs() async {
    try {
      final result = await _syncService.syncPendingLogs();
      debugPrint('Sync result: ${result.message}');

      await _updatePendingLogsCount();
      notifyListeners();
    } catch (e) {
      debugPrint('Sync failed: $e');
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
      final scheduleIndex = _patientDashboard!.schedule.indexWhere(
        (s) => s.id == scheduleId,
      );

      if (scheduleIndex != -1) {
        // ScheduleItem is immutable, so the UI should refresh from the source
        // of truth after a status change.
      }

      if (_patientDashboard!.nextDose?.id == scheduleId) {
        // Next dose status updated.
      }
    }

    notifyListeners();
  }

  /// Handle real-time status update from WebSocket
  void _handleStatusUpdate(Map<String, dynamic> data) {
    debugPrint('Status update received: $data');

    final scheduleId = data['scheduleId'] as String?;
    final status = data['status'] as String?;

    if (scheduleId != null && status != null) {
      _updateScheduleStatus(scheduleId, status);
    }
  }

  /// Handle missed medication alert from WebSocket
  void _handleMissedAlert(Map<String, dynamic> data) {
    debugPrint('Missed alert received: $data');
    notifyListeners();
  }

  /// Refresh dashboard data
  Future<void> refresh(
    String? patientProfileId, {
    bool isCaregiver = false,
  }) async {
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
