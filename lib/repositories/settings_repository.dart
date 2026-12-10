import '../core/constants/hive_keys.dart';
import '../services/storage_service.dart';
import '../services/settings_service.dart';
import '../models/app_settings_model.dart';

/// Settings repository — thin wrapper that exposes settings persistence
/// through the repository pattern so providers/screens don't touch Hive.
///
/// Delegates to [SettingsService] for the actual read/write operations.
class SettingsRepository {
  static final SettingsRepository _instance = SettingsRepository._internal();
  factory SettingsRepository() => _instance;
  SettingsRepository._internal();

  final SettingsService _settingsService = SettingsService();
  final StorageService _storage = StorageService();

  // ── Read ──────────────────────────────────────────────────────────────

  AppSettingsModel loadAll() => _settingsService.all;

  // ── Bulk write (for backend sync preparation) ─────────────────────────

  Future<void> saveAll(AppSettingsModel settings) async {
    await _storage.writeAll(settings.toJson());
  }

  // ── Individual setters delegate to SettingsService ────────────────────

  Future<void> setTheme({int? brightnessModeIndex, int? colorThemeIndex}) async {
    if (brightnessModeIndex != null) {
      await _settingsService.setBrightnessModeIndex(brightnessModeIndex);
    }
    if (colorThemeIndex != null) {
      await _settingsService.setColorThemeIndex(colorThemeIndex);
    }
  }

  Future<void> setNotificationsEnabled(bool value) =>
      _settingsService.setNotificationsEnabled(value);

  Future<void> setVibrationEnabled(bool value) =>
      _settingsService.setVibrationEnabled(value);

  Future<void> setSnoozeMinutes(int value) =>
      _settingsService.setSnoozeMinutes(value);

  Future<void> setAiPersonality(String value) =>
      _settingsService.setAiPersonality(value);

  Future<void> setAiSuggestionLevel(String value) =>
      _settingsService.setAiSuggestionLevel(value);

  Future<void> setAiAutoSchedule(bool value) =>
      _settingsService.setAiAutoSchedule(value);

  Future<void> setAiAutoPrioritize(bool value) =>
      _settingsService.setAiAutoPrioritize(value);

  Future<void> setAiSmartNotifications(bool value) =>
      _settingsService.setAiSmartNotifications(value);

  // ── App state ─────────────────────────────────────────────────────────

  bool get isFirstTime => _storage.readOrDefault<bool>(HiveKeys.firstTime, true);
  Future<void> markNotFirstTime() => _storage.write(HiveKeys.firstTime, false);
}
