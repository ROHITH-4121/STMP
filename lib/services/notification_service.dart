import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/task_model.dart';
import '../repositories/notification_repository.dart';
import 'browser_notification_stub.dart'
    if (dart.library.html) 'browser_notification_web.dart';
import 'voice_service.dart';

class NotificationService {
  static final NotificationService _notificationService =
      NotificationService._internal();

  factory NotificationService() => _notificationService;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final NotificationRepository _preferences = NotificationRepository();

  bool get _isAndroidSupported => !kIsWeb && Platform.isAndroid;

  final Map<int, Timer> _webTimers = {};
  final Map<int, Timer> _foregroundVoiceTimers = {};
  bool _permissionCheckAttempted = false;

  bool get notificationsEnabled => _preferences.notificationsEnabled;

  Future<void> init() async {
    tz.initializeTimeZones();
    if (!_isAndroidSupported) {
      if (kIsWeb) return;
      if (!Platform.isIOS) return;
    }
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: DarwinInitializationSettings(),
      );

      await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (details) {
          // Speak the notification body aloud when tapped (if voice is on)
          final body = details.payload ?? details.input ?? '';
          if (body.isNotEmpty) {
            VoiceService().speak(body);
          }
        },
      );
    } catch (e) {
      debugPrint('[NotificationService] Init failed: $e');
    }
  }

  /// Requests the platform permissions when the user enables notifications.
  /// Returns false when Android permission is denied.
  Future<bool> setNotificationsEnabled(bool enabled) async {
    if (!enabled) {
      await _preferences.setNotificationsEnabled(false);
      await cancelAll();
      return true;
    }

    var granted = true;
    _permissionCheckAttempted = true;
    if (kIsWeb) {
      granted = await requestBrowserNotificationPermission();
    }
    if (_isAndroidSupported) {
      final android =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final notificationsGranted =
          await android?.requestNotificationsPermission();
      final alarmsGranted = await android?.requestExactAlarmsPermission();
      granted = notificationsGranted != false && alarmsGranted != false;
    }
    if (!kIsWeb && Platform.isIOS) {
      final ios =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    await _preferences.setNotificationsEnabled(granted);
    return granted;
  }

  /// Requests OS permission the first time a reminder-enabled task is saved.
  /// Respect an explicit notifications-off setting without prompting.
  Future<bool> ensureReminderPermissions() async {
    if (!notificationsEnabled) return false;
    if (_permissionCheckAttempted) return true;
    return setNotificationsEnabled(true);
  }

  int taskNotificationId(String taskId) {
    // Stable across app launches and kept separate from planner IDs (100-199).
    var hash = 0;
    for (final unit in taskId.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return 1000 + hash;
  }

  Future<void> syncTaskReminder(Task task) async {
    final id = taskNotificationId(task.id);
    await cancelTaskReminders(task.id);
    if (!notificationsEnabled ||
        !task.hasReminder ||
        task.reminderType == 'none' ||
        !task.dueDate.isAfter(DateTime.now())) {
      return;
    }
    final beforeId = id + 1;
    final beforeTime = task.dueDate.subtract(const Duration(minutes: 15));
    if (beforeTime.isAfter(DateTime.now())) {
      await scheduleNotification(
        beforeId,
        'Task coming up',
        "Your task '${task.title}' is due in 15 minutes.",
        beforeTime,
      );
    }
    await scheduleNotification(
      id,
      'Task due now',
      "Your task '${task.title}' is due now.",
      task.dueDate,
    );
  }

  Future<void> cancelTaskReminders(String taskId) async {
    final id = taskNotificationId(taskId);
    await cancelNotification(id);
    await cancelNotification(id + 1);
  }

  // ── Instant notification (no TTS — it's for actions like task added) ──
  Future<void> showInstantNotification(String title, String body) async {
    if (!notificationsEnabled) return;
    if (kIsWeb) {
      await showBrowserNotification(title, body);
      return;
    }
    try {
      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        'task_channel_id',
        'Task Notifications',
        channelDescription: 'Notifications for tasks',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: _preferences.vibrationEnabled,
        styleInformation: const BigTextStyleInformation(''),
      );
      final NotificationDetails details =
          NotificationDetails(android: androidDetails);
      await flutterLocalNotificationsPlugin.show(0, title, body, details);
    } catch (e) {
      debugPrint('[NotificationService] showInstantNotification failed: $e');
    }
  }

  // ── Scheduled notification without voice (legacy) ─────────────────────
  Future<void> scheduleNotification(
      int id, String title, String body, DateTime scheduledDate) async {
    if (!notificationsEnabled) return;
    if (scheduledDate.isBefore(DateTime.now())) return;
    if (kIsWeb) {
      _webTimers.remove(id)?.cancel();
      final delay = scheduledDate.difference(DateTime.now());
      _webTimers[id] = Timer(delay, () async {
        await showInstantNotification(title, body);
        if (kIsWeb) {
          await speakBrowserNotification(body);
        } else {
          await VoiceService().speak(body);
        }
        _webTimers.remove(id);
      });
      return;
    }
    if (!_isAndroidSupported && !Platform.isIOS) return;
    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'scheduled_task_channel_id',
            'Scheduled Task Notifications',
            channelDescription: 'Scheduled notifications for tasks',
            importance: Importance.high,
            priority: Priority.high,
            enableVibration: _preferences.vibrationEnabled,
            playSound: true,
          ),
          iOS: const DarwinNotificationDetails(presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: body,
      );
      // Native scheduled notifications still alert when the app is backgrounded
      // or closed. TTS cannot run from a normal notification callback, so also
      // speak at the scheduled time while the app is actively in the foreground.
      _foregroundVoiceTimers.remove(id)?.cancel();
      _foregroundVoiceTimers[id] = Timer(
        scheduledDate.difference(DateTime.now()),
        () async {
          _foregroundVoiceTimers.remove(id);
          if (WidgetsBinding.instance.lifecycleState ==
              AppLifecycleState.resumed) {
            await VoiceService().speak(body);
          }
        },
      );
    } catch (e) {
      debugPrint('[NotificationService] scheduleNotification failed: $e');
    }
  }

  // ── Scheduled notification WITH voice TTS ─────────────────────────────
  /// Shows a push notification AND speaks the message aloud if voice is on.
  /// For scheduled future reminders: the voice will trigger when the
  /// notification fires (via onDidReceiveNotificationResponse or background handler).
  /// For immediate reminders, voice fires inline.
  Future<void> scheduleNotificationWithVoice(
      int id, String title, String body, DateTime scheduledDate) async {
    await scheduleNotification(id, title, body, scheduledDate);
  }

  // ── Immediate voice + notification ────────────────────────────────────
  Future<void> showVoiceNotification(String title, String body) async {
    await showInstantNotification(title, body);
    await VoiceService().speak(body);
  }

  Future<void> cancelNotification(int id) async {
    _webTimers.remove(id)?.cancel();
    _foregroundVoiceTimers.remove(id)?.cancel();
    if (!_isAndroidSupported && (kIsWeb || !Platform.isIOS)) return;
    try {
      await flutterLocalNotificationsPlugin.cancel(id);
    } catch (e) {
      debugPrint('[NotificationService] cancelNotification failed: $e');
    }
  }

  Future<void> cancelAll() async {
    for (final timer in _webTimers.values) {
      timer.cancel();
    }
    _webTimers.clear();
    for (final timer in _foregroundVoiceTimers.values) {
      timer.cancel();
    }
    _foregroundVoiceTimers.clear();
    if (!_isAndroidSupported && (kIsWeb || !Platform.isIOS)) return;
    try {
      await flutterLocalNotificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('[NotificationService] cancelAll failed: $e');
    }
  }

  Future<void> cancelPlannerNotifications() async {
    if (kIsWeb) return;
    if (!_isAndroidSupported && !Platform.isIOS) return;
    try {
      final pending =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.id >= 100 && request.id < 1000) {
          await flutterLocalNotificationsPlugin.cancel(request.id);
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] cancelPlannerNotifications failed: $e');
    }
  }
}
