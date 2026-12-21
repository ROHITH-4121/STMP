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

class NotificationService with WidgetsBindingObserver {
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
  final Map<int, String> _pendingVoiceOnResume = {};
  bool _permissionCheckAttempted = false;
  bool _lifecycleObserverAdded = false;

  bool get notificationsEnabled => _preferences.notificationsEnabled;

  Future<void> init() async {
    tz.initializeTimeZones();
    if (!_lifecycleObserverAdded) {
      WidgetsBinding.instance.addObserver(this);
      _lifecycleObserverAdded = true;
    }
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
      // Browser permission controls system pop-ups, but not in-tab reminders.
      // Keep the app preference enabled so web timers and foreground voice
      // reminders still work when the browser permission is denied.
      await _preferences.setNotificationsEnabled(true);
      return granted;
    }
    if (_isAndroidSupported) {
      final android =
          flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final notificationsGranted =
          await android?.requestNotificationsPermission();
      // Exact-alarm access is optional. Scheduling falls back to inexact mode
      // below, which lets reminders work without sending users to system
      // special-access settings.
      granted = notificationsGranted != false;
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
    if (!notificationsEnabled) {
      if (kIsWeb) return setNotificationsEnabled(true);
      return false;
    }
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

  /// Reminder instants for a one-time task: fifteen minutes before and due time.
  /// A reminder whose time has already passed is omitted.
  static List<DateTime> reminderTimes(DateTime dueTime, DateTime now) {
    if (!dueTime.isAfter(now)) return const [];
    final before = dueTime.subtract(const Duration(minutes: 15));
    return [if (before.isAfter(now)) before, dueTime];
  }

  Future<bool> syncTaskReminder(Task task) async {
    final id = taskNotificationId(task.id);
    await cancelTaskReminders(task.id);
    if (!task.hasReminder || task.reminderType == 'none' || task.isCompleted) {
      return true;
    }
    final times = reminderTimes(task.dueDate, DateTime.now());
    if (times.isEmpty) return true;
    if (!notificationsEnabled) return false;

    var scheduled = true;
    for (final time in times) {
      final isDueTime = time == task.dueDate;
      scheduled = await scheduleNotification(
            isDueTime ? id : id + 1,
            isDueTime ? 'Task due now' : 'Task coming up',
            isDueTime
                ? "Your task '${task.title}' is due now."
                : "Your task '${task.title}' is due in 15 minutes.",
            time,
          ) &&
          scheduled;
    }
    return scheduled;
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
      try {
        await showBrowserNotification(title, body);
      } catch (e) {
        debugPrint('[NotificationService] Browser notification failed: $e');
      }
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
  Future<bool> scheduleNotification(
      int id, String title, String body, DateTime scheduledDate) async {
    if (!notificationsEnabled || scheduledDate.isBefore(DateTime.now())) {
      return false;
    }
    if (kIsWeb) {
      _webTimers.remove(id)?.cancel();
      final delay = scheduledDate.difference(DateTime.now());
      _webTimers[id] = Timer(delay, () async {
        // Show a system notification when permitted; speaking still works in
        // the open tab when notification permission is unavailable.
        await showInstantNotification(title, body);
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          await VoiceService().speak(body);
        } else {
          _pendingVoiceOnResume[id] = body;
        }
        _webTimers.remove(id);
      });
      return true;
    }
    if (!_isAndroidSupported && !Platform.isIOS) return false;
    try {
      final notificationDetails = NotificationDetails(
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
      );
      final scheduledAt = tz.TZDateTime.from(scheduledDate, tz.local);
      try {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          id,
          title,
          body,
          scheduledAt,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: body,
        );
      } catch (exactAlarmError) {
        // Android 12+ can deny exact alarms independently of notification
        // permission. Keep reminders usable with the OS-managed inexact mode.
        debugPrint(
          '[NotificationService] Exact alarm unavailable; trying inexact mode: $exactAlarmError',
        );
        await flutterLocalNotificationsPlugin.zonedSchedule(
          id,
          title,
          body,
          scheduledAt,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: body,
        );
      }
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
          } else {
            _pendingVoiceOnResume[id] = body;
          }
        },
      );
      return true;
    } catch (e) {
      debugPrint('[NotificationService] scheduleNotification failed: $e');
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _pendingVoiceOnResume.isEmpty) {
      return;
    }
    final pending = List<String>.from(_pendingVoiceOnResume.values);
    _pendingVoiceOnResume.clear();
    for (final body in pending) {
      if (kIsWeb) {
        unawaited(VoiceService().speak(body));
      } else {
        unawaited(VoiceService().speak(body));
      }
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
    _pendingVoiceOnResume.remove(id);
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
    _pendingVoiceOnResume.clear();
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
