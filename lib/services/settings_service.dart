import '../core/constants/hive_keys.dart';
import '../core/constants/app_constants.dart';
import '../core/errors/logger.dart';
import '../models/app_settings_model.dart';
import 'storage_service.dart';
import '../api/api_client.dart';

/// Centralised settings manager with backend synchronization.
class SettingsService {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  final StorageService _storage = StorageService();
  final ApiClient _apiClient = ApiClient();
  static const String _tag = 'SettingsService';

  // ── Full settings model ───────────────────────────────────────────────

  /// Returns all settings as a typed [AppSettingsModel].
  AppSettingsModel get all => AppSettingsModel(
        brightnessModeIndex: _storage.readOrDefault(HiveKeys.brightnessModeIndex, 1),
        colorThemeIndex: _storage.readOrDefault(HiveKeys.colorThemeIndex, 0),
        fontSize: _storage.readOrDefault<double>(HiveKeys.fontSize, AppConstants.defaultFontScale),
        cornerRadius: _storage.readOrDefault<double>(HiveKeys.cornerRadius, AppConstants.defaultCornerRadius),
        animationSpeed: _storage.readOrDefault<double>(HiveKeys.animationSpeed, 1.0),
        compactMode: _storage.readOrDefault(HiveKeys.compactMode, false),
        gridView: _storage.readOrDefault(HiveKeys.gridView, false),
        notificationsEnabled: _storage.readOrDefault(HiveKeys.notificationsEnabled, true),
        vibrationEnabled: _storage.readOrDefault(HiveKeys.vibrationEnabled, true),
        snoozeMinutes: _storage.readOrDefault(HiveKeys.snoozeMinutes, AppConstants.defaultSnoozeMinutes),
        voiceEnabled: _storage.readOrDefault(HiveKeys.voiceEnabled, true),
        voiceGender: _storage.readOrDefault(HiveKeys.voiceGender, 'system'),
        voiceRate: _storage.readOrDefault<double>(HiveKeys.voiceRate, 0.5),
        voicePitch: _storage.readOrDefault<double>(HiveKeys.voicePitch, 1.0),
        voiceVolume: _storage.readOrDefault<double>(HiveKeys.voiceVolume, 0.8),
        aiAutoSchedule: _storage.readOrDefault(HiveKeys.aiAutoSchedule, true),
        aiAutoPrioritize: _storage.readOrDefault(HiveKeys.aiAutoPrioritize, true),
        aiSmartNotifications: _storage.readOrDefault(HiveKeys.aiSmartNotifications, true),
        aiPersonality: _storage.readOrDefault(HiveKeys.aiPersonality, AppConstants.defaultAiPersonality),
        aiSuggestionLevel: _storage.readOrDefault(HiveKeys.aiSuggestionLevel, AppConstants.defaultAiSuggestionLevel),
        autoBackupEnabled: _storage.readOrDefault(HiveKeys.autoBackupEnabled, false),
      );

  // ── Sync with Backend ─────────────────────────────────────────────────

  Future<void> syncWithBackend() async {
    try {
      final localSettings = all.toJson();
      AppLogger.info('Syncing settings with Django backend...', tag: _tag);
      await _apiClient.syncSettings(localSettings);
      AppLogger.info('Successfully synced settings with backend.', tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync settings with backend: $e', tag: _tag);
    }
  }

  void _triggerBackgroundSync() {
    syncWithBackend().catchError((e) {
      AppLogger.warning('Background settings sync failed: $e', tag: _tag);
    });
  }

  // ── Theme settings ────────────────────────────────────────────────────

  int get brightnessModeIndex => _storage.readOrDefault(HiveKeys.brightnessModeIndex, 1);
  Future<void> setBrightnessModeIndex(int value) async {
    await _storage.write(HiveKeys.brightnessModeIndex, value);
    _triggerBackgroundSync();
  }

  int get colorThemeIndex => _storage.readOrDefault(HiveKeys.colorThemeIndex, 0);
  Future<void> setColorThemeIndex(int value) async {
    await _storage.write(HiveKeys.colorThemeIndex, value);
    _triggerBackgroundSync();
  }

  double get fontSize => _storage.readOrDefault<double>(HiveKeys.fontSize, AppConstants.defaultFontScale);
  Future<void> setFontSize(double value) async {
    await _storage.write(HiveKeys.fontSize, value);
    _triggerBackgroundSync();
  }

  double get cornerRadius => _storage.readOrDefault<double>(HiveKeys.cornerRadius, AppConstants.defaultCornerRadius);
  Future<void> setCornerRadius(double value) async {
    await _storage.write(HiveKeys.cornerRadius, value);
    _triggerBackgroundSync();
  }

  double get animationSpeed => _storage.readOrDefault<double>(HiveKeys.animationSpeed, 1.0);
  Future<void> setAnimationSpeed(double value) async {
    await _storage.write(HiveKeys.animationSpeed, value);
    _triggerBackgroundSync();
  }

  bool get compactMode => _storage.readOrDefault(HiveKeys.compactMode, false);
  Future<void> setCompactMode(bool value) async {
    await _storage.write(HiveKeys.compactMode, value);
    _triggerBackgroundSync();
  }

  bool get gridView => _storage.readOrDefault(HiveKeys.gridView, false);
  Future<void> setGridView(bool value) async {
    await _storage.write(HiveKeys.gridView, value);
    _triggerBackgroundSync();
  }

  // ── Notification settings ─────────────────────────────────────────────

  bool get notificationsEnabled => _storage.readOrDefault(HiveKeys.notificationsEnabled, true);
  Future<void> setNotificationsEnabled(bool value) async {
    await _storage.write(HiveKeys.notificationsEnabled, value);
    _triggerBackgroundSync();
  }

  bool get vibrationEnabled => _storage.readOrDefault(HiveKeys.vibrationEnabled, true);
  Future<void> setVibrationEnabled(bool value) async {
    await _storage.write(HiveKeys.vibrationEnabled, value);
    _triggerBackgroundSync();
  }

  int get snoozeMinutes => _storage.readOrDefault(HiveKeys.snoozeMinutes, AppConstants.defaultSnoozeMinutes);
  Future<void> setSnoozeMinutes(int value) async {
    await _storage.write(HiveKeys.snoozeMinutes, value);
    _triggerBackgroundSync();
  }

  // ── Voice settings ────────────────────────────────────────────────────

  bool get voiceEnabled => _storage.readOrDefault(HiveKeys.voiceEnabled, true);
  Future<void> setVoiceEnabled(bool value) async {
    await _storage.write(HiveKeys.voiceEnabled, value);
    _triggerBackgroundSync();
  }

  String get voiceGender => _storage.readOrDefault(HiveKeys.voiceGender, 'system');
  Future<void> setVoiceGender(String value) async {
    await _storage.write(HiveKeys.voiceGender, value);
    _triggerBackgroundSync();
  }

  double get voiceRate => _storage.readOrDefault<double>(HiveKeys.voiceRate, 0.5);
  Future<void> setVoiceRate(double value) async {
    await _storage.write(HiveKeys.voiceRate, value);
    _triggerBackgroundSync();
  }

  double get voicePitch => _storage.readOrDefault<double>(HiveKeys.voicePitch, 1.0);
  Future<void> setVoicePitch(double value) async {
    await _storage.write(HiveKeys.voicePitch, value);
    _triggerBackgroundSync();
  }

  double get voiceVolume => _storage.readOrDefault<double>(HiveKeys.voiceVolume, 0.8);
  Future<void> setVoiceVolume(double value) async {
    await _storage.write(HiveKeys.voiceVolume, value);
    _triggerBackgroundSync();
  }

  // ── AI settings ───────────────────────────────────────────────────────

  bool get aiAutoSchedule => _storage.readOrDefault(HiveKeys.aiAutoSchedule, true);
  Future<void> setAiAutoSchedule(bool value) async {
    await _storage.write(HiveKeys.aiAutoSchedule, value);
    _triggerBackgroundSync();
  }

  bool get aiAutoPrioritize => _storage.readOrDefault(HiveKeys.aiAutoPrioritize, true);
  Future<void> setAiAutoPrioritize(bool value) async {
    await _storage.write(HiveKeys.aiAutoPrioritize, value);
    _triggerBackgroundSync();
  }

  bool get aiSmartNotifications => _storage.readOrDefault(HiveKeys.aiSmartNotifications, true);
  Future<void> setAiSmartNotifications(bool value) async {
    await _storage.write(HiveKeys.aiSmartNotifications, value);
    _triggerBackgroundSync();
  }

  String get aiPersonality => _storage.readOrDefault(HiveKeys.aiPersonality, AppConstants.defaultAiPersonality);
  Future<void> setAiPersonality(String value) async {
    await _storage.write(HiveKeys.aiPersonality, value);
    _triggerBackgroundSync();
  }

  String get aiSuggestionLevel => _storage.readOrDefault(HiveKeys.aiSuggestionLevel, AppConstants.defaultAiSuggestionLevel);
  Future<void> setAiSuggestionLevel(String value) async {
    await _storage.write(HiveKeys.aiSuggestionLevel, value);
    _triggerBackgroundSync();
  }

  // ── Backup settings ───────────────────────────────────────────────────

  bool get autoBackupEnabled => _storage.readOrDefault(HiveKeys.autoBackupEnabled, false);
  Future<void> setAutoBackupEnabled(bool value) async {
    await _storage.write(HiveKeys.autoBackupEnabled, value);
    _triggerBackgroundSync();
  }
}
