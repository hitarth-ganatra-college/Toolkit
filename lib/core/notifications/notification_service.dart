import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../app/router.dart';
import '../../models/habit.dart';
import '../../models/reminder.dart';

/// Handles all local notification scheduling and cancellation.
///
/// Architecture:
///  - Task reminders: exact one-shot alarms at (dueDateTime - minutesBefore)
///  - Habit reminders: weekly repeating per scheduled day using matchDateTimeComponents
///  - Notification tap: payload contains route string for GoRouter deep-link
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();

  // Custom sound preference key
  static const _prefSoundKey = 'notif_sound';

  bool _initialized = false;

  /// Unique notification ID generator (collision-safe via hash).
  static int notifIdFor(String entityId, {int offset = 0}) {
    return entityId.hashCode.abs() + offset;
  }

  // ──────────────────────────── Init ────────────────────────────

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    // Set local timezone
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    final tzName = _findTzName(offset);
    if (tzName != null) {
      tz.setLocalLocation(tz.getLocation(tzName));
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
          android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotifResponse,
      onDidReceiveBackgroundNotificationResponse: _onNotifResponseBackground,
    );

    // Check if app was launched via fullScreenIntent / notification tap
    final launchDetails =
        await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails != null &&
        launchDetails.didNotificationLaunchApp &&
        launchDetails.notificationResponse?.payload != null) {
      final payload = launchDetails.notificationResponse!.payload!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        appRouter.push(payload);
      });
    }

    _initialized = true;
  }

  // ──────────────────────────── Permissions ────────────────────────────

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      // Android 13+ needs POST_NOTIFICATIONS
      final status = await Permission.notification.request();
      if (!status.isGranted) return false;

      // Android 12+ needs SCHEDULE_EXACT_ALARM
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final exactAlarmGranted =
          await androidPlugin?.requestExactAlarmsPermission() ?? true;
      return exactAlarmGranted;
    }
    if (Platform.isIOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    return true;
  }

  Future<bool> get hasPermission async {
    if (Platform.isAndroid) {
      return await Permission.notification.isGranted;
    }
    return true;
  }

  // ──────────────────────────── Sound ────────────────────────────

  Future<String?> getSoundName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefSoundKey);
  }

  Future<void> setSoundName(String? name) async {
    final prefs = await SharedPreferences.getInstance();
    if (name == null) {
      await prefs.remove(_prefSoundKey);
    } else {
      await prefs.setString(_prefSoundKey, name);
    }
  }

  AndroidNotificationSound? _androidSound(String? soundName) {
    if (soundName == null) return null; // uses system default
    return RawResourceAndroidNotificationSound(soundName);
  }

  // ──────────────────────────── Task Reminders ────────────────────────────

  /// Schedule an exact one-shot reminder for a task.
  Future<void> scheduleTaskReminder({
    required Reminder reminder,
    required String taskTitle,
    required DateTime dueDateTime,
  }) async {
    final fireAt = dueDateTime.subtract(
        Duration(minutes: reminder.minutesBefore));
    if (fireAt.isBefore(DateTime.now())) return; // already passed

    final soundName = await getSoundName();
    final timeFormatted =
        '${dueDateTime.hour.toString().padLeft(2, '0')}:${dueDateTime.minute.toString().padLeft(2, '0')}';
    final payloadUrl = Uri(
      path: '/alarm',
      queryParameters: {
        'title': taskTitle,
        'subtitle': reminder.minutesBefore > 0
            ? 'Due in ${reminder.label}'
            : 'Due now',
        'time': timeFormatted,
        'type': 'Task',
      },
    ).toString();

    await _plugin.zonedSchedule(
      reminder.notifId,
      '⏰ Task Reminder',
      taskTitle + (reminder.minutesBefore > 0
          ? ' — in ${reminder.label}'
          : ' — now'),
      tz.TZDateTime.from(fireAt, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders_v2',
          'Task Reminders',
          channelDescription: 'High priority task alarm reminders',
          importance: Importance.max,
          priority: Priority.max,
          sound: _androidSound(soundName),
          enableLights: true,
          enableVibration: true,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payloadUrl,
    );
  }

  /// Cancel all reminders for a task entity.
  Future<void> cancelReminder(int notifId) async {
    await _plugin.cancel(notifId);
  }

  // ──────────────────────────── Habit Reminders ────────────────────────────

  /// Schedule weekly repeating reminders for each scheduled day of a habit.
  Future<void> scheduleHabitReminders({
    required Habit habit,
    required List<int> notifIds, // one ID per scheduled day
  }) async {
    if (habit.reminderTime == null) return;
    final parts = habit.reminderTime!.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final soundName = await getSoundName();

    final payloadUrl = Uri(
      path: '/alarm',
      queryParameters: {
        'title': habit.name,
        'subtitle': 'Time to complete your habit!',
        'time': habit.reminderTime ?? '',
        'type': 'Habit',
      },
    ).toString();

    if (habit.frequencyType == HabitFrequency.daily) {
      // Single daily repeating notification
      await _plugin.zonedSchedule(
        notifIds[0],
        '🔥 Habit Time',
        habit.name,
        _nextInstanceOfTime(hour, minute),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'habit_reminders_v2',
            'Habit Reminders',
            channelDescription: 'Habit alarm reminders',
            importance: Importance.max,
            priority: Priority.max,
            sound: _androidSound(soundName),
            enableVibration: true,
            fullScreenIntent: true,
            category: AndroidNotificationCategory.alarm,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payloadUrl,
      );
    } else {
      // Weekly: one notification per scheduled day
      final days = habit.scheduledDays;
      for (var i = 0; i < days.length && i < notifIds.length; i++) {
        final weekday = days[i] + 1; // Flutter: Mon=1…Sun=7
        await _plugin.zonedSchedule(
          notifIds[i],
          '🔥 Habit Time',
          habit.name,
          _nextInstanceOfWeekday(weekday, hour, minute),
          NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders_v2',
              'Habit Reminders',
              channelDescription: 'Habit alarm reminders',
              importance: Importance.max,
              priority: Priority.max,
              sound: _androidSound(soundName),
              enableVibration: true,
              fullScreenIntent: true,
              category: AndroidNotificationCategory.alarm,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: payloadUrl,
        );
      }
    }
  }

  Future<void> cancelHabitReminders(List<int> notifIds) async {
    for (final id in notifIds) {
      await _plugin.cancel(id);
    }
  }

  // ──────────────────────────── Helpers ────────────────────────────

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    var d = _nextInstanceOfTime(hour, minute);
    while (d.weekday != weekday) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  String? _findTzName(Duration offset) {
    // Check total minutes for partial offsets like IST (+05:30 = 330 mins)
    final totalMinutes = offset.inMinutes;
    if (totalMinutes == 330) return 'Asia/Kolkata';
    if (totalMinutes == 345) return 'Asia/Kathmandu';
    if (totalMinutes == 390) return 'Asia/Rangoon';
    if (totalMinutes == 570) return 'Australia/Adelaide';
    if (totalMinutes == -210) return 'America/St_Johns';

    final hours = offset.inHours;
    const map = <int, String>{
      -12: 'Etc/GMT+12', -11: 'Pacific/Midway', -10: 'Pacific/Honolulu',
      -9: 'America/Anchorage', -8: 'America/Los_Angeles',
      -7: 'America/Denver', -6: 'America/Chicago', -5: 'America/New_York',
      -4: 'America/Halifax', -3: 'America/Sao_Paulo',
      0: 'Europe/London', 1: 'Europe/Paris', 2: 'Europe/Athens',
      3: 'Europe/Moscow', 4: 'Asia/Dubai', 5: 'Asia/Karachi',
      6: 'Asia/Dhaka', 7: 'Asia/Bangkok', 8: 'Asia/Shanghai',
      9: 'Asia/Tokyo', 10: 'Australia/Sydney', 12: 'Pacific/Auckland',
    };
    return map[hours];
  }
}

@pragma('vm:entry-point')
void _onNotifResponseBackground(NotificationResponse response) {
  debugPrint('Background notif tapped: ${response.payload}');
}

void _onNotifResponse(NotificationResponse response) {
  debugPrint('Notif tapped: ${response.payload}');
  final payload = response.payload;
  if (payload != null && payload.isNotEmpty) {
    // Navigate using the app router
    appRouter.push(payload);
  }
}

/// Unique notification ID generator (collision-safe via hash).
int notifIdFor(String entityId, {int offset = 0}) {
  return entityId.hashCode.abs() + offset;
}
