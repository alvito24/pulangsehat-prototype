import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../core/config/env_config.dart';
import '../services/storage/secure_storage.dart';
import '../services/api_notification_service.dart';
import '../services/timezone_service.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/dashboard_model.dart'; // Import ScheduleItem
import '../main.dart'; // Import APP_NAVIGATOR_KEY
import '../screens/patient/critical_medication_screen.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  late IO.Socket _socket;
  final fln.FlutterLocalNotificationsPlugin _localNotifications = fln.FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  Timer? _timer;
  final TimezoneService _timezoneService = TimezoneService();
  
  final ValueNotifier<int> unreadCount = ValueNotifier(0);
  final ApiNotificationService _apiService = ApiNotificationService();

  final _scheduleUpdateController = StreamController<dynamic>.broadcast();
  Stream<dynamic> get scheduleUpdates => _scheduleUpdateController.stream;
  
  // Article generation event streams
  final _articleGeneratingController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleGenerating => _articleGeneratingController.stream;
  
  final _articleGeneratedController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleGenerated => _articleGeneratedController.stream;
  
  final _articleCompleteController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleComplete => _articleCompleteController.stream;
  
  final _articleErrorController = StreamController<String>.broadcast();
  Stream<String> get onArticleError => _articleErrorController.stream;
  
  // Article data streams (for WebSocket-based fetching)
  final _articlesDataController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesData => _articlesDataController.stream;

  final _articlesRecommendationsController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesRecommendations => _articlesRecommendationsController.stream;

  final _articlesTrendingController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesTrending => _articlesTrendingController.stream;
  
  // Track shown manual reminders to prevent duplicates
  final Set<String> _shownManualReminders = {};
  
  // Expose socket for consultation feature
  IO.Socket? get socket => _isInitialized ? _socket : null;


  Future<void> init() async {
    debugPrint('[NotificationService] ========================================');
    debugPrint('[NotificationService] init() called');
    debugPrint('[NotificationService] _isInitialized: $_isInitialized');
    
    if (_isInitialized) {
      debugPrint('[NotificationService] Already initialized, checking socket status...');
      debugPrint('[NotificationService] Socket connected: ${_socket.connected}');
      debugPrint('[NotificationService] Socket ID: ${_socket.id}');
      
      if (_socket.connected) {
        debugPrint('[NotificationService] ✅ Socket is connected');
        debugPrint('[NotificationService] ========================================');
        return;
      } else {
        debugPrint('[NotificationService] ⚠️  Socket disconnected, reconnecting...');
        _socket.connect();
        debugPrint('[NotificationService] ========================================');
        return;
      }
    }
    
    debugPrint('[NotificationService] Starting fresh initialization...');
    
    // Refresh initial count
    refreshUnreadCount();
    
    // 1. Initialize Local Notifications
    const androidSettings = fln.AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = fln.DarwinInitializationSettings();
    const initSettings = fln.InitializationSettings(android: androidSettings, iOS: iosSettings);
    
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (fln.NotificationResponse response) {
         if (response.payload != null) {
            // print("Notification tapped with payload: ${response.payload}");
            // Handle tap - ideally navigate to detail or critical screen
            // Since payload is just string ID, we might need to fetch data or just open app
         }
      },
    );
    
    // Initialize Timezone
    tz.initializeTimeZones();
    
    // Request Permissions (iOS & Android 13+)
    await _localNotifications.resolvePlatformSpecificImplementation<fln.IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    await _localNotifications.resolvePlatformSpecificImplementation<fln.AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    
    // Get and Set Local Location
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      // print("Timezone set to: $timeZoneName");
    } catch (e) {
      // print("Could not get local timezone: $e");
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    // 2. Initialize Socket
    final token = await SecureStorage().getToken();
    if (token == null) {
      debugPrint('[NotificationService] ERROR: No token found');
      throw Exception('Authentication token not found');
    }
    
    debugPrint('[NotificationService] Token found, creating socket...');
    debugPrint('[NotificationService] Connecting to: ${EnvConfig.baseUrl}');

    _socket = IO.io(EnvConfig.baseUrl, IO.OptionBuilder()
      .setTransports(['websocket'])
      .setAuth({'token': token})
      .disableAutoConnect()
      .setTimeout(10000) // 10 second timeout
      .setReconnectionDelay(2000)
      .setReconnectionDelayMax(5000)
      .enableAutoConnect()
      .build()
    );

    // Setup event listeners before connecting
    _socket.onConnect((_) async {
      debugPrint('[NotificationService] ✅ WebSocket Connected');
      
      // Sync timezone to backend
      await _timezoneService.initializeAndSync();
      
      // Validate and clean up expired notifications
      await _validateScheduledNotifications();
      
      // Sync missed schedules
      _syncMissedSchedules();
      
      // Check reminders
      checkReminders();
    });

    _socket.onDisconnect((reason) {
      debugPrint('[NotificationService] ❌ WebSocket Disconnected: $reason');
    });
    
    _socket.onConnectError((error) {
      debugPrint('[NotificationService] ❌ Connection Error: $error');
    });
    
    _socket.onError((error) {
      debugPrint('[NotificationService] ❌ Socket Error: $error');
    });
    
    _socket.on('reminder', (data) {
      // print('Reminder received: $data');
      
      // If app is in foreground, trigger critical alert immediately
      _triggerCriticalAlert(data);
      
      _showNotification(data);
      unreadCount.value++;
    });

    _socket.on('manual_reminder', (data) {
      // print('Manual reminder received from caregiver: $data');
      
      // Check if this reminder was already shown
      final reminderId = data['id']?.toString() ?? '';
      if (reminderId.isEmpty || _shownManualReminders.contains(reminderId)) {
        // print('Manual reminder already shown or invalid ID, skipping...');
        return;
      }
      
      // Mark as shown
      _shownManualReminders.add(reminderId);
      
      // Clean up old entries (keep only last 50)
      if (_shownManualReminders.length > 50) {
        final toRemove = _shownManualReminders.length - 50;
        _shownManualReminders.removeAll(_shownManualReminders.take(toRemove));
      }
      
      // Show notification
      _showManualReminderNotification(data);
      
      // If app is in foreground, show dialog
      _showManualReminderDialog(data);
      
      // Increment unread count
      unreadCount.value++;
    });

    _socket.on('schedule_updated', (data) {
      // print('Schedule updated: $data');
      _scheduleUpdateController.add(data);
    });

    // Article generation events
    _socket.on('article:generating', (data) {
      debugPrint('[NotificationService] Article generation started: $data');
      _articleGeneratingController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('article:generated', (data) {
      debugPrint('[NotificationService] New article generated: $data');
      _articleGeneratedController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('article:complete', (data) {
      debugPrint('[NotificationService] Article generation complete: $data');
      _articleCompleteController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('article:error', (data) {
      debugPrint('[NotificationService] 📚 Article generation error: $data');
      _articleErrorController.add(data?['message']?.toString() ?? 'Unknown error');
    });

    // Article data listeners (WebSocket-based fetching)
    _socket.on('articles:data', (data) {
      debugPrint('[NotificationService] 📚 articles:data received: ${data?.toString().substring(0, 100)}...');
      _articlesDataController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('articles:recommendations:data', (data) {
      debugPrint('[NotificationService] 🎯 articles:recommendations:data received');
      _articlesRecommendationsController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('articles:trending:data', (data) {
      debugPrint('[NotificationService] 📈 articles:trending:data received');
      _articlesTrendingController.add(Map<String, dynamic>.from(data ?? {}));
    });

    _socket.on('articles:error', (data) {
      debugPrint('[NotificationService] ❌ articles:error received: $data');
      _articleErrorController.add(data?['message']?.toString() ?? 'Unknown error');
    });

    // Patient connection event (for caregivers)
    _socket.on('patient:connected', (data) {
      debugPrint('[NotificationService] ========================================');
      debugPrint('[NotificationService] 👥 Patient connected event received!');
      debugPrint('[NotificationService] Data: $data');
      debugPrint('[NotificationService] ========================================');
      _showPatientConnectedNotification(data);
    });

    // Connect socket
    debugPrint('[NotificationService] Calling socket.connect()...');
    _socket.connect();
    
    // Wait for connection with timeout
    final completer = Completer<void>();
    Timer? timeoutTimer;
    
    void onConnected(_) {
      if (!completer.isCompleted) {
        timeoutTimer?.cancel();
        completer.complete();
      }
    }
    
    void onError(dynamic error) {
      if (!completer.isCompleted) {
        timeoutTimer?.cancel();
        completer.completeError('Connection failed: $error');
      }
    }
    
    _socket.once('connect', onConnected);
    _socket.once('connect_error', onError);
    
    timeoutTimer = Timer(const Duration(seconds: 10), () {
      if (!completer.isCompleted) {
        completer.completeError('Connection timeout');
      }
    });
    
    try {
      await completer.future;
      debugPrint('[NotificationService] Socket connected successfully!');
    } catch (e) {
      debugPrint('[NotificationService] Failed to connect: $e');
      throw Exception('Failed to connect to server: $e');
    }

    // Poll every 10 seconds
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
        checkReminders();
    });

    _isInitialized = true;
    debugPrint('[NotificationService] Initialization complete!');
  }

  void checkReminders() {
    if (_socket.connected) {
      _socket.emit('checkReminders');
    }
  }

  /// Validate and cancel expired scheduled notifications
  Future<void> _validateScheduledNotifications() async {
    try {
      final pendingNotifications = await _localNotifications.pendingNotificationRequests();
      
      if (pendingNotifications.isEmpty) {
        debugPrint('[NotificationService] No pending notifications to validate');
        return;
      }

      final now = DateTime.now();
      int cancelledCount = 0;

      for (final notification in pendingNotifications) {
        // Cancel all pending notifications - they will be rescheduled if still valid
        await _localNotifications.cancel(notification.id);
        cancelledCount++;
      }

      debugPrint('[NotificationService] ✅ Validated and cancelled $cancelledCount expired notifications');
    } catch (e) {
      debugPrint('[NotificationService] ❌ Error validating notifications: $e');
    }
  }

  /// Sync missed schedules with backend
  void _syncMissedSchedules() {
    if (_socket.connected) {
      debugPrint('[NotificationService] 🔄 Syncing missed schedules...');
      _socket.emit('sync:check-missed');
    }
  }

  Future<void> refreshUnreadCount() async {
    try {
      final count = await _apiService.getUnreadCount();
      unreadCount.value = count;
    } catch (e) {
      // print("Error refreshing unread count: $e");
    }
  }
  
  void _triggerCriticalAlert(Map<dynamic, dynamic> data) {
      // Check if navigator is available
      if (APP_NAVIGATOR_KEY.currentState != null) {
         try {
           final item = ScheduleItem(
              id: data['scheduleId'] ?? '',
              timeOfDay: "Sekarang", 
              medicationName: data['medicationName'] ?? 'Obat', 
              dosage: "Dosis Saat Ini", // simplified
              imageUrl: '', 
              timingRelation: 'Sesudah Makan', // default
              frequency: 'Harian',
              todayStatus: 'pending', 
              timeWindowStart: '',
              timeWindowEnd: ''
           );
           
           APP_NAVIGATOR_KEY.currentState!.push(
             MaterialPageRoute(builder: (_) => CriticalMedicationScreen(schedule: item))
           );
         } catch(e) {
           // print("Error triggering critical alert: $e");
         }
      }
  }

  Future<void> _showNotification(Map<dynamic, dynamic> data) async {
    const androidDetails = fln.AndroidNotificationDetails(
      'medication_reminders',
      'Medication Reminders',
      importance: fln.Importance.max,
      priority: fln.Priority.high,
    );
    const iosDetails = fln.DarwinNotificationDetails();
    const details = fln.NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      data['scheduleId'].hashCode,
      data['title'],
      data['body'],
      details,
      payload: data['scheduleId'],
    );
  }

  Future<void> _showManualReminderNotification(Map<dynamic, dynamic> data) async {
    const androidDetails = fln.AndroidNotificationDetails(
      'manual_reminders',
      'Manual Reminders from Caregiver',
      importance: fln.Importance.max,
      priority: fln.Priority.high,
      fullScreenIntent: true,
      category: fln.AndroidNotificationCategory.alarm,
      visibility: fln.NotificationVisibility.public,
      audioAttributesUsage: fln.AudioAttributesUsage.alarm,
    );
    const iosDetails = fln.DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: fln.InterruptionLevel.critical,
    );
    const details = fln.NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      data['id'].hashCode,
      data['title'] ?? '🔔 Pengingat dari Caregiver',
      data['body'] ?? 'Jangan lupa minum obat ya!',
      details,
      payload: data['id'],
    );
  }

  void _showManualReminderDialog(Map<dynamic, dynamic> data) {
    // Check if navigator is available
    if (APP_NAVIGATOR_KEY.currentState != null && APP_NAVIGATOR_KEY.currentContext != null) {
      try {
        final context = APP_NAVIGATOR_KEY.currentContext!;
        
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.notifications_active, color: Colors.orange, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data['title'] ?? '🔔 Pengingat dari Caregiver',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['body'] ?? 'Jangan lupa minum obat ya!',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  if (data['data'] != null && data['data']['caregiverName'] != null) ...[
                    const Divider(),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          'Dari: ${data['data']['caregiverName']}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Show medication info if available
                  if (data['data'] != null && data['data']['medicationName'] != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.medication, color: Colors.orange.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data['data']['medicationName'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                // If this is a medication reminder with scheduleId, show action buttons
                if (data['data'] != null && data['data']['scheduleId'] != null) ...[
                  TextButton.icon(
                    onPressed: () async {
                      Navigator.of(dialogContext).pop();
                      // Mark as skipped - no action needed, already skipped
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Obat tetap dilewati'),
                          backgroundColor: Colors.grey,
                        ),
                      );
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Lewati'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      Navigator.of(dialogContext).pop();
                      
                      // Show loading
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              SizedBox(width: 16),
                              Text('Menyimpan...'),
                            ],
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                      
                      try {
                        // Update schedule status to completed
                        final storage = SecureStorage();
                        final token = await storage.getToken();
                        
                        if (token != null) {
                          final response = await http.put(
                            Uri.parse('${EnvConfig.baseUrl}/medications/schedules/${data['data']['scheduleId']}/complete'),
                            headers: {
                              'Authorization': 'Bearer $token',
                              'Content-Type': 'application/json',
                            },
                          );
                          
                          if (response.statusCode == 200) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.white),
                                    SizedBox(width: 12),
                                    Text('Berhasil! Status diperbarui menjadi sudah minum'),
                                  ],
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            throw Exception('Failed to update status');
                          }
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal memperbarui status: ${e.toString()}'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Sudah Minum'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),
                ] else ...[
                  // General reminder - just close button
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Mengerti'),
                  ),
                ],
              ],
            );
          },
        );
      } catch (e) {
        // print("Error showing manual reminder dialog: $e");
      }
    }
  }

  Future<void> cancelAllReminders() async {
    await _localNotifications.cancelAll();
    // print("All local reminders cancelled.");
  }

  Future<void> scheduleReminders(List<ScheduleItem> schedules) async {
    await cancelAllReminders();

    final now = DateTime.now();
    int scheduledCount = 0;
    int skippedCount = 0;

    for (final schedule in schedules) {
      // Skip if already completed or skipped
      if (schedule.todayStatus == 'completed' || schedule.todayStatus == 'skipped') {
        skippedCount++;
        continue;
      }

      DateTime? scheduledDate;
      try {
        String timeStr = schedule.timeOfDay;
        if (schedule.timeWindowStart.isNotEmpty) {
          timeStr = schedule.timeWindowStart;
        } else if (timeStr.contains('-')) {
          timeStr = timeStr.split('-')[0].trim();
        }

        final parts = timeStr.split(':');
        if (parts.length != 2) continue;

        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);

        scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);

        // ✅ VALIDASI: Skip if notification time has passed
        if (scheduledDate.isBefore(now)) {
          debugPrint('[NotificationService] Skipping past notification: ${schedule.medicationName} at $scheduledDate');
          skippedCount++;
          continue;
        }

        // ✅ VALIDASI: Skip if window has expired
        if (schedule.timeWindowEnd.isNotEmpty) {
          final endParts = schedule.timeWindowEnd.split(':');
          if (endParts.length == 2) {
            final endHour = int.parse(endParts[0]);
            final endMinute = int.parse(endParts[1]);
            final windowEnd = DateTime(now.year, now.month, now.day, endHour, endMinute);
            
            if (now.isAfter(windowEnd)) {
              debugPrint('[NotificationService] Skipping expired window: ${schedule.medicationName} (window ended at ${schedule.timeWindowEnd})');
              skippedCount++;
              continue;
            }
          }
        }

        await _localNotifications.zonedSchedule(
          schedule.id.hashCode,
          "Waktunya Minum Obat",
          "Waktunya minum ${schedule.medicationName} (${schedule.dosage})",
          tz.TZDateTime.from(scheduledDate, tz.local),
          const fln.NotificationDetails(
            android: fln.AndroidNotificationDetails(
              'medication_reminders',
              'Medication Reminders',
              importance: fln.Importance.max,
              priority: fln.Priority.high,
              fullScreenIntent: true, // Show as full screen intent (Alarm style)
              category: fln.AndroidNotificationCategory.alarm,
              visibility: fln.NotificationVisibility.public,
              audioAttributesUsage: fln.AudioAttributesUsage.alarm,
            ),
            iOS: fln.DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              interruptionLevel: fln.InterruptionLevel.critical, // iOS Critical Alert (requires entitlement)
            ),
          ),
          uiLocalNotificationDateInterpretation: fln.UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: fln.AndroidScheduleMode.alarmClock, // Parse as Alarm Clock
        );
        scheduledCount++;
      } catch (e) {
        debugPrint("Error scheduling reminder for ${schedule.medicationName}: $e");
      }
    }
    debugPrint("[NotificationService] ✅ Scheduled $scheduledCount local reminders (skipped $skippedCount expired/completed)");
  }

  // ===================== Article WebSocket Methods =====================

  /// Emit articles:fetch to get articles list via WebSocket
  void fetchArticles({int page = 1, int limit = 10, String? category, String? difficulty}) {
    if (!_isInitialized || !_socket.connected) {
      debugPrint('[NotificationService] ⚠️ fetchArticles: Socket not connected (initialized=$_isInitialized, connected=${_socket.connected})');
      return;
    }
    debugPrint('[NotificationService] 📚 Emitting articles:fetch page=$page limit=$limit');
    _socket.emit('articles:fetch', {
      'page': page,
      'limit': limit,
      if (category != null) 'category': category,
      if (difficulty != null) 'difficulty': difficulty,
    });
  }

  /// Emit articles:recommendations to get recommendations via WebSocket
  void fetchRecommendations({int limit = 5}) {
    if (!_isInitialized || !_socket.connected) {
      debugPrint('[NotificationService] ⚠️ fetchRecommendations: Socket not connected (initialized=$_isInitialized, connected=${_socket.connected})');
      return;
    }
    debugPrint('[NotificationService] 🎯 Emitting articles:recommendations');
    _socket.emit('articles:recommendations', {'limit': limit});
  }

  /// Emit articles:trending to get trending articles via WebSocket
  void fetchTrending({int limit = 5}) {
    if (!_isInitialized || !_socket.connected) {
      debugPrint('[NotificationService] ⚠️ fetchTrending: Socket not connected (initialized=$_isInitialized, connected=${_socket.connected})');
      return;
    }
    debugPrint('[NotificationService] 📈 Emitting articles:trending');
    _socket.emit('articles:trending', {'limit': limit});
  }

  /// Emit articles:refresh to trigger article generation via WebSocket
  void refreshArticles({String? category}) {
    if (!_isInitialized) {
      debugPrint('[NotificationService] ⚠️ refreshArticles: Socket not initialized');
      return;
    }
    if (!_socket.connected) {
      debugPrint('[NotificationService] ⚠️ refreshArticles: Socket not connected');
      return;
    }
    debugPrint('[NotificationService] 🔄 Emitting articles:refresh');
    _socket.emit('articles:refresh', {
      if (category != null) 'category': category,
    });
  }

  void dispose() {
    _socket.disconnect();
    _socket.dispose();
    _isInitialized = false;
  }

  /// Show notification when a patient successfully connects to caregiver
  Future<void> _showPatientConnectedNotification(Map<dynamic, dynamic> data) async {
    debugPrint('[NotificationService] Showing patient connected notification');
    
    const androidDetails = fln.AndroidNotificationDetails(
      'patient_connections',
      'Patient Connections',
      importance: fln.Importance.high,
      priority: fln.Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const iosDetails = fln.DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = fln.NotificationDetails(android: androidDetails, iOS: iosDetails);

    final patientName = data['patientName'] ?? 'Pasien';
    
    await _localNotifications.show(
      data['patientId'].hashCode,
      '👥 Pasien Baru Terhubung',
      '$patientName berhasil terhubung dengan Anda',
      details,
      payload: data['patientId'],
    );

    // Show dialog if app is in foreground
    _showPatientConnectedDialog(data);
  }

  /// Show dialog when patient connects (for caregivers)
  void _showPatientConnectedDialog(Map<dynamic, dynamic> data) {
    if (APP_NAVIGATOR_KEY.currentState != null && APP_NAVIGATOR_KEY.currentContext != null) {
      try {
        final context = APP_NAVIGATOR_KEY.currentContext!;
        final patientName = data['patientName'] ?? 'Pasien';
        final patientEmail = data['patientEmail'] ?? '';
        
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pasien Terhubung',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$patientName berhasil terhubung dengan Anda!',
                    style: const TextStyle(fontSize: 16),
                  ),
                  if (patientEmail.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.email, color: Colors.blue.shade700, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              patientEmail,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blue.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Anda sekarang dapat memantau jadwal obat dan kesehatan pasien ini.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      } catch (e) {
        debugPrint('[NotificationService] Error showing patient connected dialog: $e');
      }
    }
  }
}
