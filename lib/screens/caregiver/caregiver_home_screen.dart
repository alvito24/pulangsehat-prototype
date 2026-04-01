import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../core/theme.dart';
import '../../services/user_service.dart';
import '../../services/medication_service.dart';
import '../../services/api_notification_service.dart';
import '../../services/notification_service.dart';
import '../../services/dashboard_cache_service.dart';
import '../../models/dashboard_model.dart';
import '../../utils/schedule_utils.dart';
import '../../utils/snackbar_utils.dart';
import '../../utils/secure_logger.dart';
import '../notification_list_screen.dart';
import 'connect_patient_screen.dart';
import 'dart:async';

class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({super.key});

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  final MedicationService _medicationService = MedicationService();
  final UserService _userService = UserService();
  final ApiNotificationService _notificationService = ApiNotificationService();
  
  bool _isLoading = true;
  List<ScheduleItem> _upcomingSchedules = [];
  List<PatientData> _patients = [];
  int _selectedPatientIndex = 0;
  String _caregiverName = 'Caregiver';
  String? _caregiverProfileImage;
  int _unreadNotificationCount = 0;
  
  // Performance optimizations
  final Map<String, List<ScheduleItem>> _sortedSchedulesCache = {};
  final Map<String, Map<String, int>> _complianceCache = {};
  final ScheduleLookup _scheduleLookup = ScheduleLookup();
  
  // WebSocket state
  io.Socket? _socket;
  String _syncStatus = 'connecting'; // 'connected', 'disconnected', 'connecting'
  DateTime? _lastSyncTime;
  StreamSubscription? _socketSubscription;
  Timer? _reconnectTimer;
  
  // WebSocket listener references (for proper cleanup)
  void Function(dynamic)? _statusUpdateListener;
  void Function(dynamic)? _missedAlertListener;
  void Function(dynamic)? _patientConnectedListener;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadCaregiverName();
    _loadUnreadNotificationCount();
    _initializeWebSocket();
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _reconnectTimer?.cancel();
    
    // Proper socket cleanup - remove only our listeners
    if (_socket != null) {
      if (_statusUpdateListener != null) {
        _socket!.off('medication:status-update', _statusUpdateListener);
      }
      if (_missedAlertListener != null) {
        _socket!.off('medication:missed-alert', _missedAlertListener);
      }
      if (_patientConnectedListener != null) {
        _socket!.off('patient:connected', _patientConnectedListener);
      }
      // Don't call clearListeners() or disconnect() - socket is shared with NotificationService
      _socket = null;
    }
    
    // Clear caches to free memory
    _sortedSchedulesCache.clear();
    _complianceCache.clear();
    _scheduleLookup.clear();
    ScheduleUtils.clearTimeCache();
    
    super.dispose();
  }

  /// Initialize WebSocket connection for real-time updates
  Future<void> _initializeWebSocket() async {
    try {
      // Use existing socket from NotificationService if available
      final notificationSocket = NotificationService().socket;
      
      if (notificationSocket != null && notificationSocket.connected) {
        debugPrint('[CaregiverHome] Using existing socket from NotificationService');
        _socket = notificationSocket;
        _setupSocketListeners();
        setState(() {
          _syncStatus = 'connected';
          _lastSyncTime = DateTime.now();
        });
        return;
      }
      
      debugPrint('[CaregiverHome] NotificationService socket not available, waiting...');
      // Wait a bit for NotificationService to initialize
      await Future.delayed(const Duration(milliseconds: 500));
      
      final retrySocket = NotificationService().socket;
      if (retrySocket != null && retrySocket.connected) {
        debugPrint('[CaregiverHome] Socket now available after retry');
        _socket = retrySocket;
        _setupSocketListeners();
        setState(() {
          _syncStatus = 'connected';
          _lastSyncTime = DateTime.now();
        });
      } else {
        debugPrint('[CaregiverHome] Socket still not available, will use polling');
        setState(() {
          _syncStatus = 'disconnected';
        });
      }
    } catch (e) {
      debugPrint('[CaregiverHome] Error initializing WebSocket: $e');
      setState(() {
        _syncStatus = 'disconnected';
      });
    }
  }

  /// Setup WebSocket event listeners
  void _setupSocketListeners() {
    if (_socket == null) return;
    
    debugPrint('[CaregiverHome] Setting up socket listeners');
    
    // Store listener functions for proper cleanup
    _statusUpdateListener = (data) {
      SecureLogger.logSocket(event: 'medication:status-update', data: data);
      _handleMedicationStatusUpdate(data);
    };
    
    _missedAlertListener = (data) {
      SecureLogger.logSocket(event: 'medication:missed-alert', data: data);
      _handleMissedMedicationAlert(data);
    };
    
    _patientConnectedListener = (data) {
      SecureLogger.logSocket(event: 'patient:connected', data: data);
      _handlePatientConnected(data);
    };
    
    // Connection state listeners
    _socket!.onConnect((_) {
      debugPrint('[CaregiverHome] ✅ Socket connected');
      if (mounted) {
        setState(() {
          _syncStatus = 'connected';
          _lastSyncTime = DateTime.now();
        });
      }
    });
    
    _socket!.onDisconnect((_) {
      debugPrint('[CaregiverHome] ❌ Socket disconnected');
      if (mounted) {
        setState(() {
          _syncStatus = 'disconnected';
        });
        
        // Auto-reconnect after 5 seconds
        _scheduleReconnect();
      }
    });
    
    _socket!.onConnectError((error) {
      debugPrint('[CaregiverHome] ❌ Socket connection error: $error');
      if (mounted) {
        setState(() {
          _syncStatus = 'disconnected';
        });
        
        // Auto-reconnect after 10 seconds on error
        _scheduleReconnect(delay: 10);
      }
    });
    
    // Register event listeners
    _socket!.on('medication:status-update', _statusUpdateListener!);
    _socket!.on('medication:missed-alert', _missedAlertListener!);
    _socket!.on('patient:connected', _patientConnectedListener!);
  }

  /// Schedule WebSocket reconnection
  void _scheduleReconnect({int delay = 5}) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delay), () {
      if (mounted && _syncStatus == 'disconnected') {
        debugPrint('[CaregiverHome] Attempting to reconnect WebSocket...');
        _initializeWebSocket();
      }
    });
  }

  /// Handle medication status update from WebSocket (Optimized)
  void _handleMedicationStatusUpdate(dynamic data) {
    try {
      final scheduleId = data['scheduleId'] as String?;
      final newStatus = data['status'] as String?;
      final patientId = data['patientId'] as String?;
      
      if (scheduleId == null || newStatus == null) {
        debugPrint('[CaregiverHome] Invalid medication update data');
        return;
      }
      
      debugPrint('[CaregiverHome] Updating schedule $scheduleId to status $newStatus');
      
      // Use efficient O(1) lookup instead of nested loops
      final scheduleIndex = _scheduleLookup.findScheduleIndex(scheduleId);
      if (scheduleIndex == null) {
        debugPrint('[CaregiverHome] Schedule $scheduleId not found in index');
        return;
      }
      
      final patient = _patients[scheduleIndex.patientIndex];
      final schedule = patient.schedules[scheduleIndex.scheduleIndex];
      
      // Targeted state update - only update the specific schedule
      setState(() {
        patient.schedules[scheduleIndex.scheduleIndex] = ScheduleItem(
          id: schedule.id,
          timeOfDay: schedule.timeOfDay,
          timeWindowStart: schedule.timeWindowStart,
          timeWindowEnd: schedule.timeWindowEnd,
          medicationName: schedule.medicationName,
          dosage: schedule.dosage,
          imageUrl: schedule.imageUrl,
          timingRelation: schedule.timingRelation,
          frequency: schedule.frequency,
          reminderTime: schedule.reminderTime,
          todayStatus: newStatus,
          instructions: schedule.instructions,
          patientName: schedule.patientName,
          patientId: schedule.patientId,
        );
        
        // Clear affected caches
        _complianceCache.remove(patient.userId);
        _lastSyncTime = DateTime.now();
      });
      
      // Show snackbar notification
      if (mounted) {
        final statusText = newStatus == 'completed' ? 'meminum' : 'melewati';
        if (newStatus == 'completed') {
          SnackBarUtils.showSuccess(
            context,
            '${patient.name} telah $statusText ${schedule.medicationName}',
          );
        } else {
          SnackBarUtils.showWarning(
            context,
            '${patient.name} telah $statusText ${schedule.medicationName}',
          );
        }
      }
    } catch (e) {
      debugPrint('[CaregiverHome] Error handling medication update: $e');
    }
  }

  /// Handle missed medication alert from WebSocket (Optimized)
  void _handleMissedMedicationAlert(dynamic data) {
    try {
      final scheduleId = data['scheduleId'] as String?;
      final patientName = data['patientName'] as String?;
      final medicationName = data['medicationName'] as String?;
      
      if (scheduleId == null) return;
      
      // Use efficient lookup instead of nested loops
      final scheduleIndex = _scheduleLookup.findScheduleIndex(scheduleId);
      if (scheduleIndex == null) return;
      
      final patient = _patients[scheduleIndex.patientIndex];
      final schedule = patient.schedules[scheduleIndex.scheduleIndex];
      
      // Targeted state update
      setState(() {
        patient.schedules[scheduleIndex.scheduleIndex] = ScheduleItem(
          id: schedule.id,
          timeOfDay: schedule.timeOfDay,
          timeWindowStart: schedule.timeWindowStart,
          timeWindowEnd: schedule.timeWindowEnd,
          medicationName: schedule.medicationName,
          dosage: schedule.dosage,
          imageUrl: schedule.imageUrl,
          timingRelation: schedule.timingRelation,
          frequency: schedule.frequency,
          reminderTime: schedule.reminderTime,
          todayStatus: 'missed',
          instructions: schedule.instructions,
          patientName: schedule.patientName,
          patientId: schedule.patientId,
        );
        
        // Clear affected caches
        _complianceCache.remove(patient.userId);
        _lastSyncTime = DateTime.now();
      });
      
      // Show critical alert
      if (mounted) {
        SnackBarUtils.showWithAction(
          context,
          '⚠️ $patientName melewatkan $medicationName',
          actionLabel: 'Telepon',
          onAction: () {
            _showSendReminderDialog(patient.userId, patient.name);
          },
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        );
      }
    } catch (e) {
      debugPrint('[CaregiverHome] Error handling missed alert: $e');
    }
  }

  /// Handle patient connected event
  void _handlePatientConnected(dynamic data) {
    debugPrint('[CaregiverHome] Patient connected, refreshing data...');
    // Clear cache and reload to get fresh data
    DashboardCacheService.clearDashboardCache();
    _loadData();
  }

  Future<void> _loadCaregiverName() async {
    try {
      final profile = await _userService.getProfile();
      if (mounted) {
        setState(() {
          _caregiverName = profile.name ?? 'Caregiver';
          _caregiverProfileImage = profile.profileImageUrl;
        });
      }
    } catch (e) {
      debugPrint('Error loading caregiver name: $e');
    }
  }

  Future<void> _loadUnreadNotificationCount() async {
    try {
      final notifications = await _notificationService.getNotifications();
      final unreadCount = notifications.where((n) => !n.isRead).length;
      if (mounted) {
        setState(() {
          _unreadNotificationCount = unreadCount;
        });
      }
    } catch (e) {
      debugPrint('Error loading unread notification count: $e');
    }
  }

  /// Optimized data loading with caching
  Future<void> _loadData({bool forceRefresh = false}) async {
    try {
      CaregiverDashboardModel? dashboard;
      
      // Try to get cached data first (unless force refresh)
      if (!forceRefresh) {
        dashboard = await DashboardCacheService.getCachedDashboard();
        if (dashboard != null) {
          debugPrint('[CaregiverHome] Using cached dashboard data');
          _updateStateFromDashboard(dashboard);
          return;
        }
      }
      
      debugPrint('[CaregiverHome] Fetching fresh dashboard data');
      
      // Fetch fresh data
      dashboard = await _medicationService.getCaregiverDashboard();
      
      // Cache the successful result
      await DashboardCacheService.cacheDashboard(dashboard);
      
      if (mounted) {
        setState(() {
          _upcomingSchedules = dashboard!.upcomingSchedules;
          _patients = dashboard.patients;
          _isLoading = false;
          
          // Clear caches when new data arrives
          _sortedSchedulesCache.clear();
          _complianceCache.clear();
          
          // Rebuild schedule index for efficient lookups
          _scheduleLookup.buildIndex(_patients);
        });
      }
    } catch (e) {
      debugPrint('Error loading home data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        SnackBarUtils.showError(context, 'Gagal memuat data: $e');
      }
    }
  }
  
  /// Helper method to update state from dashboard (reduces code duplication)
  void _updateStateFromDashboard(CaregiverDashboardModel dashboard) {
    if (mounted) {
      setState(() {
        _upcomingSchedules = dashboard.upcomingSchedules;
        _patients = dashboard.patients;
        _isLoading = false;
        
        // Rebuild schedule index for efficient lookups
        _scheduleLookup.buildIndex(_patients);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPatient = _patients.isNotEmpty && _selectedPatientIndex < _patients.length
        ? _patients[_selectedPatientIndex]
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // Header handles top padding
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await DashboardCacheService.clearDashboardCache();
                await _loadData(forceRefresh: true);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    _buildTitleSection(),
                      if (_patients.isNotEmpty) ...[
                        _buildPatientSelector(),
                        if (selectedPatient != null) ...[
                          _buildHorizontalStatsHeroCard(selectedPatient),
                          _buildTimelineSection(selectedPatient),
                        ],
                      ] else
                        _buildEmptyPatientState(),
                    const SizedBox(height: 100), // Bottom padding for navbar
                  ],
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
          child: Row(
            children: [
              // Profile Avatar (Figma style - border maroon)
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF7E0B48),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: _caregiverProfileImage != null
                      ? Image.network(
                          _caregiverProfileImage!,
                          width: 45,
                          height: 45,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.grey[200],
                              child: Text(
                                _caregiverName.isNotEmpty ? _caregiverName[0].toUpperCase() : 'C',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF7E0B48),
                                ),
                              ),
                            );
                          },
                        )
                      : CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.grey[200],
                          child: Text(
                            _caregiverName.isNotEmpty ? _caregiverName[0].toUpperCase() : 'C',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF7E0B48),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              // Greeting Text (Figma style - "Hi" bold, name regular)
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Hi',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7E0B48),
                        ),
                      ),
                      TextSpan(
                        text: ', ',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF7E0B48),
                        ),
                      ),
                      TextSpan(
                        text: _caregiverName.split(' ')[0],
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF7E0B48),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Notification Bell (Figma style - solid maroon background)
              InkWell(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotificationListScreen(),
                    ),
                  );
                  _loadUnreadNotificationCount();
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7E0B48),
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(
                          Icons.notifications,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      // Red dot badge - only show if there are unread notifications
                      if (_unreadNotificationCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF4444),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Pemantuan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7E0B48),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today,
                  color: const Color(0xFF7E0B48),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _getCurrentDateString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF7E0B48),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getCurrentDateString() {
    final now = DateTime.now();
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Widget _buildPatientSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_patients.length, (index) {
                final patient = _patients[index];
                final isSelected = _selectedPatientIndex == index;
                final patientName = patient.name.split(' ')[0];
                
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPatientIndex = index;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF7E0B48) : Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected 
                                ? const Color(0xFF7E0B48).withOpacity(0.3)
                                : Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        patientName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : const Color(0xFF7E0B48).withOpacity(0.5),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }



  String _getTimingRelationText(String timingRelation) {
    switch (timingRelation.toLowerCase()) {
      case 'before_meal':
        return 'Sebelum Makan';
      case 'after_meal':
        return 'Setelah Makan';
      case 'with_meal':
        return 'Bersama Makan';
      case 'anytime':
        return 'Kapan Saja';
      default:
        return timingRelation;
    }
  }

  Widget _buildHorizontalStatsHeroCard(PatientData patient) {
    // Use cached compliance calculations (major performance improvement)
    final stats = _getComplianceStats(patient);
    final completedCount = stats['completed']!;
    final missedCount = stats['missed']!;
    final lateCount = stats['late']!;
    final skippedCount = stats['skipped']!;
    final pendingCount = stats['pending']!;
    final totalCount = stats['total']!;

    // Calculate compliance percentage
    final compliancePercentage = totalCount > 0 ? (completedCount / totalCount) : 0.0;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7E0B48), // Deep magenta
            Color(0xFF4A0629), // Dark accent
          ],
          stops: [0.34, 0.88],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Main content row
          Row(
            children: [
              // Patient Avatar (Left)
              SizedBox(
                width: 65,
                height: 65,
                child: Transform.translate(
                  offset: const Offset(0, 22),
                  child: OverflowBox(
                    maxHeight: 120,
                    alignment: Alignment.bottomCenter,
                    child: Image.asset(
                      'assets/images/perawat.png',
                      fit: BoxFit.fitWidth,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 26),
              // Progress Bar Section (Right)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Progress bar label
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kepatuhan Hari Ini',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${(compliancePercentage * 100).round()}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Segmented progress bar
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: totalCount > 0
                          ? Row(
                              children: [
                                // Completed (Green)
                                if (completedCount > 0)
                                  Expanded(
                                    flex: completedCount,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4CAF50),
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(6),
                                          bottomLeft: const Radius.circular(6),
                                          topRight: Radius.circular(
                                            missedCount + lateCount + skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                          bottomRight: Radius.circular(
                                            missedCount + lateCount + skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Missed (Red)
                                if (missedCount > 0)
                                  Expanded(
                                    flex: missedCount,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE53935),
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(completedCount == 0 ? 6 : 0),
                                          bottomLeft: Radius.circular(completedCount == 0 ? 6 : 0),
                                          topRight: Radius.circular(
                                            lateCount + skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                          bottomRight: Radius.circular(
                                            lateCount + skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Late (Orange) - Grace period
                                if (lateCount > 0)
                                  Expanded(
                                    flex: lateCount,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF9800),
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(
                                            completedCount + missedCount == 0 ? 6 : 0,
                                          ),
                                          bottomLeft: Radius.circular(
                                            completedCount + missedCount == 0 ? 6 : 0,
                                          ),
                                          topRight: Radius.circular(
                                            skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                          bottomRight: Radius.circular(
                                            skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Skipped (Orange - lighter shade)
                                if (skippedCount > 0)
                                  Expanded(
                                    flex: skippedCount,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFB74D),
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(
                                            completedCount + missedCount + lateCount == 0 ? 6 : 0,
                                          ),
                                          bottomLeft: Radius.circular(
                                            completedCount + missedCount + lateCount == 0 ? 6 : 0,
                                          ),
                                          topRight: Radius.circular(pendingCount == 0 ? 6 : 0),
                                          bottomRight: Radius.circular(pendingCount == 0 ? 6 : 0),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Pending (Grey)
                                if (pendingCount > 0)
                                  Expanded(
                                    flex: pendingCount,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.5),
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(
                                            completedCount + missedCount + lateCount + skippedCount == 0 ? 6 : 0,
                                          ),
                                          bottomLeft: Radius.circular(
                                            completedCount + missedCount + lateCount + skippedCount == 0 ? 6 : 0,
                                          ),
                                          topRight: const Radius.circular(6),
                                          bottomRight: const Radius.circular(6),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),
                    // Progress bar details
                    Text(
                      '$completedCount dari $totalCount obat telah diminum',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultPatientAvatar(String name) {
    return Container(
      width: 64,
      height: 64,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'P',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF7E0B48),
          ),
        ),
      ),
    );
  }

  /// Get sorted schedules with caching (Performance Optimized)
  List<ScheduleItem> _getSortedSchedules(PatientData patient) {
    final cacheKey = patient.userId;
    
    // Return cached result if available
    if (_sortedSchedulesCache.containsKey(cacheKey)) {
      return _sortedSchedulesCache[cacheKey]!;
    }
    
    // Sort and cache the result
    final sorted = ScheduleUtils.sortSchedulesByTime(patient.schedules);
    _sortedSchedulesCache[cacheKey] = sorted;
    
    return sorted;
  }
  
  /// Get compliance statistics with caching (Performance Optimized)
  Map<String, int> _getComplianceStats(PatientData patient) {
    final cacheKey = patient.userId;
    
    // Return cached result if available
    if (_complianceCache.containsKey(cacheKey)) {
      return _complianceCache[cacheKey]!;
    }
    
    // Calculate and cache the result
    final stats = ScheduleUtils.calculateCompliance(patient.schedules);
    _complianceCache[cacheKey] = stats;
    
    return stats;
  }

  Widget _buildTimelineSection(PatientData patient) {
    if (patient.schedules.isEmpty) {
      return _buildEmptyScheduleState();
    }

    // Use cached sorted schedules
    final sortedSchedules = _getSortedSchedules(patient);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row (Figma style - simple labels)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 70,
                  child: Text(
                    'Waktu',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[500],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Obat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Timeline rows grouped by time
          ...() {
            // Group schedules by time
            final Map<String, List<ScheduleItem>> groupedByTime = {};
            for (var schedule in sortedSchedules) {
              if (!groupedByTime.containsKey(schedule.timeOfDay)) {
                groupedByTime[schedule.timeOfDay] = [];
              }
              groupedByTime[schedule.timeOfDay]!.add(schedule);
            }
            
            return groupedByTime.entries.map((entry) {
              final timeOfDay = entry.key;
              final schedules = entry.value;
              return _buildTimelineGroup(timeOfDay, schedules);
            }).toList();
          }(),
        ],
      ),
    );
  }

  Widget _buildTimelineGroup(String timeOfDay, List<ScheduleItem> schedules) {
    // Check if any schedule in this time group is active
    final isActive = schedules.any((s) {
      final status = s.todayStatus.toLowerCase();
      return status == 'completed' || status == 'missed' || status == 'skipped' || status == 'due';
    });
    
    // Calculate total height for vertical line (approximate)
    final lineHeight = (schedules.length * 140.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column with vertical line
          SizedBox(
            width: 70,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Time text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeOfDay,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isActive ? const Color(0xFF7E0B48) : Colors.grey[400],
                        ),
                      ),
                      Text(
                        'WIB',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: isActive ? Colors.grey[600] : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
                // Vertical line (shared for same time)
                Container(
                  width: 3,
                  height: lineHeight,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF7E0B48) : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Medication cards column
          Expanded(
            child: Column(
              children: schedules.asMap().entries.map((entry) {
                final index = entry.key;
                final schedule = entry.value;
                return Container(
                  margin: EdgeInsets.only(bottom: index < schedules.length - 1 ? 16 : 0),
                  child: RepaintBoundary(
                    key: ValueKey(schedule.id),
                    child: _buildTimelineRow(schedule, index),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineRow(ScheduleItem schedule, int index) {
    final todayStatus = schedule.todayStatus.toLowerCase();
    
    // Determine styling based on status
    Color iconBgColor;
    String statusText;
    Color statusBadgeColor;
    bool showCallButton = false;

    switch (todayStatus) {
      case 'completed':
        iconBgColor = const Color(0xFF4CAF50);
        statusText = 'SUDAH MINUM';
        statusBadgeColor = const Color(0xFF4CAF50);
        break;
      case 'missed':
        iconBgColor = const Color(0xFFE53935);
        statusText = 'TERLEWAT';
        statusBadgeColor = const Color(0xFFE53935);
        showCallButton = true;
        break;
      case 'late':
        iconBgColor = const Color(0xFFFF9800);
        statusText = 'TERLAMBAT';
        statusBadgeColor = const Color(0xFFFF9800);
        showCallButton = true; // Show call button for late medications
        break;
      case 'skipped':
        iconBgColor = const Color(0xFFFF9800);
        statusText = 'DILEWATI';
        statusBadgeColor = const Color(0xFFFF9800);
        break;
      case 'due':
        iconBgColor = const Color(0xFF2196F3); // Blue for due
        statusText = 'WAKTUNYA MINUM';
        statusBadgeColor = const Color(0xFF2196F3);
        break;
      default: // pending
        iconBgColor = const Color(0xFF7E0B48);
        statusText = 'BELUM WAKTUNYA';
        statusBadgeColor = Colors.grey[400]!;
    }

    // Medication card only (no time column, handled by group)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Medication icon (Figma style - rounded square)
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.medication_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      
                      const SizedBox(width: 12),
                      
                      // Medication info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Medication name
                            Text(
                              schedule.medicationName,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF7E0B48),
                              ),
                            ),
                            
                            const SizedBox(height: 2),
                            
                            // Dosage
                            Text(
                              schedule.dosage,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                            
                            const SizedBox(height: 4),
                            
                            // Timing relation with icon (Figma style)
                            Row(
                              children: [
                                Icon(
                                  Icons.restaurant,
                                  size: 14,
                                  color: const Color(0xFF7E0B48),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _getTimingRelationText(schedule.timingRelation),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF7E0B48),
                                  ),
                                ),
                              ],
                            ),
                            
                            // Status badge (caregiver mode addition)
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusBadgeColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: statusBadgeColor, width: 1),
                              ),
                              child: Text(
                                statusText,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: statusBadgeColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      
                    ],
                  ),
                ),
                
                // Contact button for missed medications
                if (showCallButton) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // Find the patient data to get the correct userId
                        final patient = _patients.firstWhere(
                          (p) => p.schedules.any((s) => s.id == schedule.id),
                          orElse: () => _patients[_selectedPatientIndex],
                        );
                        _showSendReminderDialog(patient.userId, schedule.patientName!, schedule: schedule);
                      },
                      icon: const Icon(Icons.phone_rounded, size: 16),
                      label: Text(
                        'Hubungi',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE53935),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
      ],
    );
  }

  Widget _buildEmptyScheduleState() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.medication_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak Ada Jadwal Obat',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pasien belum memiliki jadwal minum obat hari ini',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPatientState() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum Ada Pasien',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Hubungkan dengan pasien untuk mulai monitoring',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ConnectPatientScreen(),
                ),
              );
            },
            icon: const Icon(Icons.person_add_rounded),
            label: const Text('Hubungkan Pasien'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7E0B48),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSendReminderDialog(String patientUserId, String patientName, {ScheduleItem? schedule}) async {
    String selectedMessage = 'default';
    bool isSending = false;
    
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Kirim Pengingat',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkAccent,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Patient info
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              patientName,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.darkAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Medication info if available
                    if (schedule != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red[100]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.medication_rounded, color: Colors.red[700], size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    schedule.medicationName,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red[900],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${schedule.dosage} • ${schedule.timeOfDay}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: Colors.red[700],
                              ),
                            ),
                            if (schedule.todayStatus == 'missed') ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.warning_rounded, color: Colors.red[700], size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Terlewat',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red[700],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    
                    const SizedBox(height: 16),
                    
                    // Message templates
                    Text(
                      'Pilih Pesan:',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    _buildMessageOption(
                      value: 'default',
                      selected: selectedMessage == 'default',
                      icon: Icons.notifications_rounded,
                      title: 'Pengingat Umum',
                      message: 'Jangan lupa minum obat sesuai jadwal ya!',
                      onTap: () => setDialogState(() => selectedMessage = 'default'),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    _buildMessageOption(
                      value: 'gentle',
                      selected: selectedMessage == 'gentle',
                      icon: Icons.favorite_rounded,
                      title: 'Pengingat Lembut',
                      message: 'Halo, sudah waktunya minum obat. Jaga kesehatan ya! 💊',
                      onTap: () => setDialogState(() => selectedMessage = 'gentle'),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    _buildMessageOption(
                      value: 'urgent',
                      selected: selectedMessage == 'urgent',
                      icon: Icons.priority_high_rounded,
                      title: 'Pengingat Penting',
                      message: 'Penting! Segera minum obat yang terlewat. Kesehatan Anda prioritas kami.',
                      onTap: () => setDialogState(() => selectedMessage = 'urgent'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSending ? null : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'Batal',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      color: isSending ? Colors.grey : AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: isSending ? null : () async {
                    setDialogState(() => isSending = true);
                    
                    try {
                      String message;
                      switch (selectedMessage) {
                        case 'gentle':
                          message = 'Halo, sudah waktunya minum obat. Jaga kesehatan ya! 💊';
                          break;
                        case 'urgent':
                          message = 'Penting! Segera minum obat yang terlewat. Kesehatan Anda prioritas kami.';
                          break;
                        default:
                          message = 'Jangan lupa minum obat sesuai jadwal ya!';
                      }
                      
                      // Add medication details if available
                      if (schedule != null) {
                        message = 'Pengingat: ${schedule.medicationName} ${schedule.dosage} pada ${schedule.timeOfDay}. $message';
                      }
                      
                      await _notificationService.sendManualReminder(
                        patientUserId: patientUserId,
                        message: message,
                        scheduleId: schedule?.id,
                      );
                      
                      if (mounted) {
                        Navigator.of(dialogContext).pop();
                        
                        SnackBarUtils.showSuccess(
                          context,
                          'Pengingat berhasil dikirim ke $patientName',
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        Navigator.of(dialogContext).pop();
                        
                        String errorMessage = 'Gagal mengirim pengingat';
                        final errorString = e.toString().toLowerCase();
                        
                        if (errorString.contains('401') || errorString.contains('unauthorized')) {
                          errorMessage = 'Sesi Anda telah berakhir. Silakan login kembali.';
                        } else if (errorString.contains('403') || errorString.contains('forbidden')) {
                          errorMessage = 'Anda tidak memiliki akses ke pasien ini.';
                        } else if (errorString.contains('network') || errorString.contains('connection')) {
                          errorMessage = 'Tidak ada koneksi internet. Periksa koneksi Anda.';
                        } else if (errorString.contains('timeout')) {
                          errorMessage = 'Koneksi timeout. Silakan coba lagi.';
                        }
                        
                        SnackBarUtils.showError(context, errorMessage);
                      }
                    }
                  },
                  icon: isSending 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    isSending ? 'Mengirim...' : 'Kirim',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  Widget _buildMessageOption({
    required String value,
    required bool selected,
    required IconData icon,
    required String title,
    required String message,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.grey[300]!,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? AppColors.primary : Colors.grey[600],
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primary : AppColors.darkAccent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: Colors.grey[600],
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}