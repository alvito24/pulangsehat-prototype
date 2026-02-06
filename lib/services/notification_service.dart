import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../core/config/env_config.dart';
import '../services/storage/secure_storage.dart';
import '../services/api_notification_service.dart';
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
  
  final ValueNotifier<int> unreadCount = ValueNotifier(0);
  final ApiNotificationService _apiService = ApiNotificationService();

  final _scheduleUpdateController = StreamController<dynamic>.broadcast();
  Stream<dynamic> get scheduleUpdates => _scheduleUpdateController.stream;
  
  // Expose socket for consultation feature
  IO.Socket? get socket => _isInitialized ? _socket : null;

  Future<void> init() async {
    if (_isInitialized) {
      debugPrint('[NotificationService] Already initialized, checking socket status...');
      if (_socket.connected) {
        debugPrint('[NotificationService] Socket is connected');
        return;
      } else {
        debugPrint('[NotificationService] Socket disconnected, reconnecting...');
        _socket.connect();
        return;
      }
    }
    
    debugPrint('[NotificationService] Starting initialization...');
    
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
            print("Notification tapped with payload: ${response.payload}");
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
      print("Timezone set to: $timeZoneName");
    } catch (e) {
      print("Could not get local timezone: $e");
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
    _socket.onConnect((_) {
      debugPrint('[NotificationService] ✅ WebSocket Connected');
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
      print('Reminder received: $data');
      
      // If app is in foreground, trigger critical alert immediately
      _triggerCriticalAlert(data);
      
      _showNotification(data);
      unreadCount.value++;
    });

    _socket.on('schedule_updated', (data) {
      print('Schedule updated: $data');
      _scheduleUpdateController.add(data);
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

  Future<void> refreshUnreadCount() async {
    try {
      final count = await _apiService.getUnreadCount();
      unreadCount.value = count;
    } catch (e) {
      print("Error refreshing unread count: $e");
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
           print("Error triggering critical alert: $e");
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

  Future<void> cancelAllReminders() async {
    await _localNotifications.cancelAll();
    print("All local reminders cancelled.");
  }

  Future<void> scheduleReminders(List<ScheduleItem> schedules) async {
    await cancelAllReminders();

    final now = DateTime.now();
    int scheduledCount = 0;

    for (final schedule in schedules) {
      if (schedule.todayStatus == 'completed' || schedule.todayStatus == 'skipped') continue;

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

        if (scheduledDate.isBefore(now)) continue;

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
        print("Error scheduling reminder for ${schedule.medicationName}: $e");
      }
    }
    print("Scheduled $scheduledCount local reminders.");
  }

  void dispose() {
    _socket.disconnect();
    _socket.dispose();
    _isInitialized = false;
  }
}
