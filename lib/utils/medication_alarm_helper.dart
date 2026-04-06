import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/dashboard_model.dart';

/// Helper class for scheduling local medication alarms
/// Works offline using flutter_local_notifications
class MedicationAlarmHelper {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Initialize notification plugin
  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  /// Request notification permissions (iOS)
  static Future<bool> requestPermissions() async {
    final result = await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    return result ?? true;
  }

  /// Schedule alarms for all medication schedules
  static Future<void> scheduleAlarms(List<ScheduleItem> schedules) async {
    await cancelAllAlarms();

    for (final schedule in schedules) {
      await _scheduleAlarm(schedule);
    }

    debugPrint('Scheduled ${schedules.length} medication alarms');
  }

  /// Schedule a single alarm
  static Future<void> _scheduleAlarm(ScheduleItem schedule) async {
    try {
      final time = _parseTime(schedule.reminderTime ?? schedule.timeOfDay);
      final scheduledDate = _nextInstanceOfTime(time);

      await _notifications.zonedSchedule(
        schedule.id.hashCode,
        'Waktunya Minum Obat',
        '${schedule.medicationName} ${schedule.dosage}',
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'medication_reminder',
            'Pengingat Obat',
            channelDescription: 'Notifikasi pengingat minum obat',
            importance: Importance.max,
            priority: Priority.high,
            sound: const RawResourceAndroidNotificationSound('alarm'),
            playSound: true,
            enableVibration: true,
            fullScreenIntent: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'alarm.aiff',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: schedule.id,
      );

      debugPrint(
        'Scheduled alarm for ${schedule.medicationName} at ${schedule.timeOfDay}',
      );
    } catch (e) {
      debugPrint('Error scheduling alarm for ${schedule.medicationName}: $e');
    }
  }

  /// Parse time string (HH:mm) to TimeOfDay-like structure
  static _TimeOfDay _parseTime(String timeString) {
    final parts = timeString.split(':');
    return _TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  /// Get next instance of a specific time
  static tz.TZDateTime _nextInstanceOfTime(_TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  /// Cancel all alarms
  static Future<void> cancelAllAlarms() async {
    await _notifications.cancelAll();
    debugPrint('Cancelled all medication alarms');
  }

  /// Cancel a specific alarm
  static Future<void> cancelAlarm(String scheduleId) async {
    await _notifications.cancel(scheduleId.hashCode);
    debugPrint('Cancelled alarm for schedule: $scheduleId');
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    final scheduleId = response.payload;
    debugPrint('Notification tapped for schedule: $scheduleId');
  }

  /// Show immediate notification (for testing)
  static Future<void> showTestNotification() async {
    await _notifications.show(
      0,
      'Test Notification',
      'This is a test medication reminder',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medication_reminder',
          'Pengingat Obat',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }
}

/// Simple time class
class _TimeOfDay {
  final int hour;
  final int minute;

  _TimeOfDay({required this.hour, required this.minute});
}
