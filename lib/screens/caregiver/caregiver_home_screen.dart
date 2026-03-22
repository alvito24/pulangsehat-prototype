import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../core/theme.dart';
import '../../services/user_service.dart';
import '../../services/medication_service.dart';
import '../../services/api_notification_service.dart';
import '../../services/article_service.dart';
import '../../services/notification_service.dart';
import '../../services/dashboard_cache_service.dart';
import '../../models/dashboard_model.dart';
import '../../models/health_article.dart';
import '../../utils/schedule_utils.dart';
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
  final ArticleService _articleService = ArticleService();
  
  bool _isLoading = true;
  List<ScheduleItem> _upcomingSchedules = [];
  List<PatientData> _patients = [];
  List<HealthArticle> _recommendedArticles = [];
  int _selectedPatientIndex = 0;
  String _caregiverName = 'Caregiver';
  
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

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadCaregiverName();
    _initializeWebSocket();
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _reconnectTimer?.cancel();
    
    // Proper socket cleanup
    if (_socket != null) {
      _socket!.clearListeners();
      _socket!.disconnect();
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
    
    // Medication status update event
    _socket!.on('medication:status-update', (data) {
      debugPrint('[CaregiverHome] 📊 Medication status update received: $data');
      _handleMedicationStatusUpdate(data);
    });
    
    // Missed medication alert event
    _socket!.on('medication:missed-alert', (data) {
      debugPrint('[CaregiverHome] ⚠️ Missed medication alert received: $data');
      _handleMissedMedicationAlert(data);
    });
    
    // Patient connected event
    _socket!.on('patient:connected', (data) {
      debugPrint('[CaregiverHome] 👥 Patient connected: $data');
      _handlePatientConnected(data);
    });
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  newStatus == 'completed' ? Icons.check_circle : Icons.cancel,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${patient.name} telah $statusText ${schedule.medicationName}'),
                ),
              ],
            ),
            backgroundColor: newStatus == 'completed' ? Colors.green : Colors.orange,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('⚠️ $patientName melewatkan $medicationName'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Telepon',
              textColor: Colors.white,
              onPressed: () {
                _showSendReminderDialog(patient.userId, patient.name);
              },
            ),
          ),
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
        });
      }
    } catch (e) {
      debugPrint('Error loading caregiver name: $e');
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
      
      // Load article recommendations in parallel
      List<HealthArticle> articles = [];
      try {
        articles = await _articleService.getRecommendations(limit: 5);
      } catch (e) {
        debugPrint("Error loading article recommendations: $e");
      }
      
      if (mounted) {
        setState(() {
          _upcomingSchedules = dashboard!.upcomingSchedules;
          _patients = dashboard.patients;
          _recommendedArticles = articles;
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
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
      backgroundColor: const Color(0xFFF5F5F5),
      body: _isLoading 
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
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.darkAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            children: [
              // Profile Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    _caregiverName.isNotEmpty ? _caregiverName[0].toUpperCase() : 'C',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Greeting Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, ${_caregiverName.split(' ')[0]}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Caregiver Dashboard',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
              // Notification Bell
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotificationListScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Status Pemantauan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7E0B48),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF7E0B48).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  color: const Color(0xFF7E0B48),
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  _getCurrentDateString(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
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
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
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
                final relation = _getRelationText(index);
                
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
                        '$patientName ($relation)',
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

  String _getRelationText(int index) {
    // Mock relations - in real app, store in database
    switch (index % 3) {
      case 0:
        return 'Ayah';
      case 1:
        return 'Kakak';
      case 2:
        return 'Adik';
      default:
        return 'Keluarga';
    }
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
    final skippedCount = stats['skipped']!;
    final pendingCount = stats['pending']!;
    final totalCount = stats['total']!;

    // Calculate compliance percentage
    final compliancePercentage = totalCount > 0 ? (completedCount / totalCount) : 0.0;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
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
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF7E0B48).withOpacity(0.2),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: patient.profileImageUrl != null
                      ? Image.network(
                          patient.profileImageUrl!,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildDefaultPatientAvatar(patient.name);
                          },
                        )
                      : _buildDefaultPatientAvatar(patient.name),
                ),
              ),
              const SizedBox(width: 20),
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
                            color: Colors.grey[700],
                          ),
                        ),
                        Text(
                          '${(compliancePercentage * 100).round()}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF7E0B48),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Segmented progress bar
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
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
                                            missedCount + skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                          bottomRight: Radius.circular(
                                            missedCount + skippedCount + pendingCount == 0 ? 6 : 0,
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
                                            skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                          bottomRight: Radius.circular(
                                            skippedCount + pendingCount == 0 ? 6 : 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Skipped (Orange)
                                if (skippedCount > 0)
                                  Expanded(
                                    flex: skippedCount,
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
                                        color: Colors.grey[400],
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(
                                            completedCount + missedCount + skippedCount == 0 ? 6 : 0,
                                          ),
                                          bottomLeft: Radius.circular(
                                            completedCount + missedCount + skippedCount == 0 ? 6 : 0,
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
                        color: Colors.grey[600],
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

    // Use cached sorted schedules (major performance improvement)
    final sortedSchedules = _getSortedSchedules(patient);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  'Waktu',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  'Jadwal',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Timeline rows with RepaintBoundary for performance
          ...sortedSchedules.asMap().entries.map((entry) {
            final index = entry.key;
            final schedule = entry.value;
            return RepaintBoundary(
              key: ValueKey(schedule.id),
              child: _buildTimelineRow(schedule, index),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTimelineRow(ScheduleItem schedule, int index) {
    final todayStatus = schedule.todayStatus.toLowerCase();
    
    // Determine if this timeline should be active (completed or missed)
    final bool isActive = todayStatus == 'completed' || todayStatus == 'missed';
    
    // Determine styling based on status
    Color iconBgColor;
    IconData icon;
    String statusText;
    Color statusBadgeColor;
    bool showCallButton = false;

    switch (todayStatus) {
      case 'completed':
        iconBgColor = const Color(0xFF4CAF50);
        icon = Icons.medication_rounded;
        statusText = 'SUDAH MINUM';
        statusBadgeColor = const Color(0xFF4CAF50);
        break;
      case 'missed':
        iconBgColor = const Color(0xFFE53935);
        icon = Icons.medication_rounded;
        statusText = 'TERLEWAT';
        statusBadgeColor = const Color(0xFFE53935);
        showCallButton = true;
        break;
      case 'skipped':
        iconBgColor = const Color(0xFFFF9800);
        icon = Icons.medication_rounded;
        statusText = 'DILEWATI';
        statusBadgeColor = const Color(0xFFFF9800);
        break;
      default: // pending
        iconBgColor = const Color(0xFF7E0B48);
        icon = Icons.medication_rounded;
        statusText = 'BELUM WAKTUNYA';
        statusBadgeColor = Colors.grey[400]!;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column (Left) - Fixed width
          SizedBox(
            width: 60,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule.timeOfDay,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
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
          
          // Vertical line
          Container(
            width: 3,
            height: showCallButton ? 100 : 70,
            margin: const EdgeInsets.only(left: 10, right: 15, top: 5),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF7E0B48) : Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Medication card (Right) - Takes remaining space
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Main card content
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Medication icon
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 20,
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
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF7E0B48),
                              ),
                            ),
                            
                            const SizedBox(height: 2),
                            
                            // Dosage
                            Text(
                              schedule.dosage,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[600],
                              ),
                            ),
                            
                            // Timing relation
                            Text(
                              _getTimingRelationText(schedule.timingRelation),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(width: 8),
                      
                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusBadgeColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusText,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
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
                      onPressed: () => _showSendReminderDialog(schedule.patientId!, schedule.patientName!),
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
            ),
          ),
        ],
      ),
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

  Future<void> _showSendReminderDialog(String patientId, String patientName) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.phone_rounded,
                color: Color(0xFF7E0B48),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Kirim Pengingat',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7E0B48),
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Kirim pengingat minum obat kepada $patientName?',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Batal',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  // Send reminder via notification service
                  await _notificationService.sendManualReminder(
                    patientUserId: patientId,
                    message: 'Pengingat minum obat dari caregiver',
                  );
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Pengingat berhasil dikirim ke $patientName'),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.error, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Gagal mengirim pengingat: $e'),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7E0B48),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Kirim',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}