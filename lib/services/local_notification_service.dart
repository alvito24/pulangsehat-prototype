import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/dashboard_model.dart';

/// Handles local notifications (display & scheduling).
/// Extracted from NotificationService to follow Single Responsibility Principle.
class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final fln.FlutterLocalNotificationsPlugin _plugin = fln.FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  fln.FlutterLocalNotificationsPlugin get plugin => _plugin;
  bool get isInitialized => _isInitialized;

  /// Initialize local notifications and timezone.
  Future<void> init({
    void Function(fln.NotificationResponse)? onTap,
  }) async {
    if (_isInitialized) return;

    const androidSettings = fln.AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = fln.DarwinInitializationSettings();
    const initSettings = fln.InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (fln.NotificationResponse response) {
        if (response.payload != null && onTap != null) {
          // Delegate tap handling
        }
      },
    );

    // Initialize timezone
    tz.initializeTimeZones();

    // Request Permissions
    await _plugin
        .resolvePlatformSpecificImplementation<fln.IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<fln.AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // Set timezone
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    _isInitialized = true;
  }

  /// Show an immediate notification.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isCritical = false,
  }) async {
    final androidDetails = fln.AndroidNotificationDetails(
      isCritical ? 'manual_reminders' : 'medication_reminders',
      isCritical ? 'Manual Reminders from Caregiver' : 'Medication Reminders',
      importance: fln.Importance.max,
      priority: fln.Priority.high,
      fullScreenIntent: isCritical,
      category: isCritical ? fln.AndroidNotificationCategory.alarm : null,
      visibility: isCritical ? fln.NotificationVisibility.public : null,
      audioAttributesUsage: isCritical ? fln.AudioAttributesUsage.alarm : fln.AudioAttributesUsage.notification,
    );
    final iosDetails = fln.DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: isCritical ? fln.InterruptionLevel.critical : fln.InterruptionLevel.active,
    );
    final details = fln.NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _plugin.show(id, title, body, details, payload: payload);
  }

  /// Cancel all scheduled local notifications.
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Schedule local notifications for medication reminders.
  Future<int> scheduleReminders(List<ScheduleItem> schedules) async {
    await cancelAll();

    final now = DateTime.now();
    int scheduledCount = 0;

    for (final schedule in schedules) {
      if (schedule.todayStatus == 'completed' || schedule.todayStatus == 'skipped') continue;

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

        final scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
        if (scheduledDate.isBefore(now)) continue;

        await _plugin.zonedSchedule(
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
              fullScreenIntent: true,
              category: fln.AndroidNotificationCategory.alarm,
              visibility: fln.NotificationVisibility.public,
              audioAttributesUsage: fln.AudioAttributesUsage.alarm,
            ),
            iOS: fln.DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              interruptionLevel: fln.InterruptionLevel.critical,
            ),
          ),
          uiLocalNotificationDateInterpretation:
              fln.UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: fln.AndroidScheduleMode.alarmClock,
        );
        scheduledCount++;
      } catch (e) {
        debugPrint("[LocalNotificationService] Error scheduling: $e");
      }
    }

    return scheduledCount;
  }
}
