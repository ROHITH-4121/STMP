import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'voice_service.dart';

class NotificationService {
  static final NotificationService _notificationService =
      NotificationService._internal();

  factory NotificationService() => _notificationService;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool get _isAndroidSupported => !kIsWeb && Platform.isAndroid;

  Future<void> init() async {
    tz.initializeTimeZones();
    if (!_isAndroidSupported) return;
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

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

  // ── Instant notification (no TTS — it's for actions like task added) ──
  Future<void> showInstantNotification(String title, String body) async {
    if (!_isAndroidSupported) return;
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'task_channel_id',
        'Task Notifications',
        channelDescription: 'Notifications for tasks',
        importance: Importance.max,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(''),
      );
      const NotificationDetails details =
          NotificationDetails(android: androidDetails);
      await flutterLocalNotificationsPlugin.show(0, title, body, details);
    } catch (e) {
      debugPrint('[NotificationService] showInstantNotification failed: $e');
    }
  }

  // ── Scheduled notification without voice (legacy) ─────────────────────
  Future<void> scheduleNotification(
      int id, String title, String body, DateTime scheduledDate) async {
    if (!_isAndroidSupported) return;
    if (scheduledDate.isBefore(DateTime.now())) return;
    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'scheduled_task_channel_id',
            'Scheduled Task Notifications',
            channelDescription: 'Scheduled notifications for tasks',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: body,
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
    // Schedule the push notification
    await scheduleNotification(id, title, body, scheduledDate);

    // If the scheduled time is within the next 30 seconds, also speak inline
    final diff = scheduledDate.difference(DateTime.now());
    if (diff.isNegative || diff.inSeconds < 30) {
      await VoiceService().speak(body);
    }
  }

  // ── Immediate voice + notification ────────────────────────────────────
  Future<void> showVoiceNotification(String title, String body) async {
    await showInstantNotification(title, body);
    await VoiceService().speak(body);
  }

  Future<void> cancelNotification(int id) async {
    if (!_isAndroidSupported) return;
    try {
      await flutterLocalNotificationsPlugin.cancel(id);
    } catch (e) {
      debugPrint('[NotificationService] cancelNotification failed: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_isAndroidSupported) return;
    try {
      await flutterLocalNotificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('[NotificationService] cancelAll failed: $e');
    }
  }
}
