import '../core/constants/hive_keys.dart';
import '../services/storage_service.dart';

/// Repository for notification preferences persistence.
///
/// Thin wrapper so notification settings are accessed through
/// the repository pattern, not directly from Hive in UI code.
class NotificationRepository {
  static final NotificationRepository _instance = NotificationRepository._internal();
  factory NotificationRepository() => _instance;
  NotificationRepository._internal();

  final StorageService _storage = StorageService();

  bool get notificationsEnabled =>
      _storage.readOrDefault<bool>(HiveKeys.notificationsEnabled, true);

  bool get vibrationEnabled =>
      _storage.readOrDefault<bool>(HiveKeys.vibrationEnabled, true);

  int get snoozeMinutes =>
      _storage.readOrDefault<int>(HiveKeys.snoozeMinutes, 10);

  Future<void> setNotificationsEnabled(bool value) =>
      _storage.write(HiveKeys.notificationsEnabled, value);

  Future<void> setVibrationEnabled(bool value) =>
      _storage.write(HiveKeys.vibrationEnabled, value);

  Future<void> setSnoozeMinutes(int value) =>
      _storage.write(HiveKeys.snoozeMinutes, value);
}
