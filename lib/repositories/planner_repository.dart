import '../core/constants/hive_keys.dart';
import '../core/errors/logger.dart';
import '../models/planner_settings_model.dart';
import '../models/schedule_entry_model.dart';
import '../services/storage_service.dart';
import '../api/api_client.dart';

/// Repository for AI Planner persistence and backend synchronization.
class PlannerRepository {
  static final PlannerRepository _instance = PlannerRepository._internal();
  factory PlannerRepository() => _instance;
  PlannerRepository._internal();

  static const String _tag = 'PlannerRepository';
  final StorageService _storage = StorageService();
  final ApiClient _apiClient = ApiClient();

  // ── Onboarding ────────────────────────────────────────────────────────

  bool get isOnboarded =>
      _storage.readOrDefault<bool>(HiveKeys.plannerOnboarded, false);

  // ── Settings ──────────────────────────────────────────────────────────

  Map<String, dynamic>? _cachedSettings(String? email) {
    final data = _storage.read<Map>(HiveKeys.plannerSettings, forUser: email);
    if (data == null) return null;
    try {
      return Map<String, dynamic>.from(data);
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>>? _cachedSchedule(String? email) {
    final data = _storage.read<List>(HiveKeys.plannerSchedule, forUser: email);
    if (data == null) return null;
    try {
      return data.map((item) => Map<String, dynamic>.from(item)).toList();
    } catch (_) {
      return null;
    }
  }

  PlannerSettingsModel loadCachedSettings({String? forUser}) {
    final data = _cachedSettings(forUser ?? _storage.currentUserEmail);
    if (data == null) return PlannerSettingsModel.defaults;
    try {
      return PlannerSettingsModel.fromJson(data);
    } catch (e) {
      AppLogger.warning('Failed to parse cached planner settings: $e',
          tag: _tag);
      return PlannerSettingsModel.defaults;
    }
  }

  List<ScheduleEntryModel> loadCachedSchedule({String? forUser}) {
    final data = _cachedSchedule(forUser ?? _storage.currentUserEmail);
    if (data == null) return [];
    try {
      return data.map(ScheduleEntryModel.fromJson).toList();
    } catch (e) {
      AppLogger.warning('Failed to parse cached schedule: $e', tag: _tag);
      return [];
    }
  }

  Future<PlannerSettingsModel> loadSettings({String? forUser}) async {
    final email = (forUser ?? _storage.currentUserEmail)?.toLowerCase().trim();
    final cached = loadCachedSettings(forUser: email);
    if (email == null || email.isEmpty) return cached;

    // Keep the local account view available while remote data loads. Ignore a
    // late response after the app has switched to a different signed-in user.
    try {
      final remoteSettings = await _apiClient.getPlannerSettings();
      if (_storage.currentUserEmail != email) return cached;
      final settings = PlannerSettingsModel.fromJson(
          Map<String, dynamic>.from(remoteSettings));
      await _storage.write(HiveKeys.plannerSettings, settings.toJson(),
          forUser: email);
      AppLogger.info('Planner settings synced from backend.', tag: _tag);
      return settings;
    } catch (e) {
      AppLogger.warning(
          'Failed to load planner settings from backend: $e. Falling back to local cache.',
          tag: _tag);
    }
    return cached;
  }

  Future<void> saveSettings(PlannerSettingsModel settings,
      {String? forUser}) async {
    final email = (forUser ?? _storage.currentUserEmail)?.toLowerCase().trim();
    // Save locally first
    await _storage.write(HiveKeys.plannerSettings, settings.toJson(),
        forUser: email);
    await _storage.write(HiveKeys.plannerOnboarded, true, forUser: email);
    AppLogger.debug('Planner settings saved locally', tag: _tag);

    // Sync to backend
    if (email == null || email.isEmpty || _storage.currentUserEmail != email) {
      return;
    }
    try {
      await _apiClient.updatePlannerSettings(settings.toJson());
      AppLogger.info('Planner settings synced to Django backend', tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync settings to backend: $e', tag: _tag);
    }
  }

  // ── Schedule ──────────────────────────────────────────────────────────

  Future<List<ScheduleEntryModel>> loadSchedule({String? forUser}) async {
    final email = (forUser ?? _storage.currentUserEmail)?.toLowerCase().trim();
    final cached = loadCachedSchedule(forUser: email);
    if (email == null || email.isEmpty) return cached;
    try {
      final remoteSchedule = await _apiClient.getSchedule();
      if (_storage.currentUserEmail != email) return cached;
      final list = remoteSchedule
          .map((item) =>
              ScheduleEntryModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      // An empty response often means the backend has not generated a plan
      // yet; retain the account's local copy instead of clearing it.
      if (list.isEmpty && cached.isNotEmpty) return cached;
      await saveSchedule(list, forUser: email);
      AppLogger.info('Schedule loaded and synced from Django backend.',
          tag: _tag);
      return list;
    } catch (e) {
      AppLogger.warning(
          'Failed to load schedule from backend: $e. Falling back to local cache.',
          tag: _tag);
    }

    return cached;
  }

  Future<void> saveSchedule(List<ScheduleEntryModel> schedule,
      {String? forUser}) async {
    await _storage.write(
      HiveKeys.plannerSchedule,
      schedule.map((e) => e.toJson()).toList(),
      forUser: forUser ?? _storage.currentUserEmail,
    );
  }

  Future<void> updateScheduleEntry(ScheduleEntryModel entry) async {
    try {
      await _apiClient.updateScheduleEntry(entry.id, entry.toJson());
      AppLogger.info('Schedule entry ${entry.id} updated on backend',
          tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync schedule entry ${entry.id} update: $e',
          tag: _tag);
    }
  }

  // ── Reset ─────────────────────────────────────────────────────────────

  Future<void> resetAll({String? forUser}) async {
    await _storage.delete(HiveKeys.plannerSettings, forUser: forUser);
    await _storage.delete(HiveKeys.plannerOnboarded, forUser: forUser);
    await _storage.delete(HiveKeys.plannerSchedule, forUser: forUser);
    await _storage.delete(HiveKeys.plannerHistory, forUser: forUser);
    await _storage.delete(HiveKeys.plannerAdaptiveLearning, forUser: forUser);
    AppLogger.info('Planner data reset locally', tag: _tag);
  }
}
