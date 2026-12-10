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

  Future<PlannerSettingsModel> loadSettings() async {
    // 1. Try to sync settings from Django backend first
    try {
      final remoteSettings = await _apiClient.getPlannerSettings();
      final settings = PlannerSettingsModel.fromJson(Map<String, dynamic>.from(remoteSettings));
      await _storage.write(HiveKeys.plannerSettings, settings.toJson());
      AppLogger.info('Planner settings synced from backend.', tag: _tag);
      return settings;
    } catch (e) {
      AppLogger.warning('Failed to load planner settings from backend: $e. Falling back to local cache.', tag: _tag);
    }

    // 2. Fallback to Hive cache
    final data = _storage.read<Map>(HiveKeys.plannerSettings);
    if (data == null) return PlannerSettingsModel.defaults;
    try {
      return PlannerSettingsModel.fromJson(Map<String, dynamic>.from(data));
    } catch (e) {
      AppLogger.warning('Failed to parse planner settings: $e', tag: _tag);
      return PlannerSettingsModel.defaults;
    }
  }

  Future<void> saveSettings(PlannerSettingsModel settings) async {
    // Save locally first
    await _storage.write(HiveKeys.plannerSettings, settings.toJson());
    await _storage.write(HiveKeys.plannerOnboarded, true);
    AppLogger.debug('Planner settings saved locally', tag: _tag);

    // Sync to backend
    try {
      await _apiClient.updatePlannerSettings(settings.toJson());
      AppLogger.info('Planner settings synced to Django backend', tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync settings to backend: $e', tag: _tag);
    }
  }

  // ── Schedule ──────────────────────────────────────────────────────────

  Future<List<ScheduleEntryModel>> loadSchedule() async {
    // 1. Try to load from backend
    try {
      final remoteSchedule = await _apiClient.getSchedule();
      final list = remoteSchedule
          .map((item) => ScheduleEntryModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      await saveSchedule(list);
      AppLogger.info('Schedule loaded and synced from Django backend.', tag: _tag);
      return list;
    } catch (e) {
      AppLogger.warning('Failed to load schedule from backend: $e. Falling back to local cache.', tag: _tag);
    }

    // 2. Fallback to local cache
    final data = _storage.read<List>(HiveKeys.plannerSchedule);
    if (data == null) return [];
    try {
      return data
          .map((item) => ScheduleEntryModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      AppLogger.warning('Failed to parse schedule: $e', tag: _tag);
      return [];
    }
  }

  Future<void> saveSchedule(List<ScheduleEntryModel> schedule) async {
    await _storage.write(
      HiveKeys.plannerSchedule,
      schedule.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> updateScheduleEntry(ScheduleEntryModel entry) async {
    try {
      await _apiClient.updateScheduleEntry(entry.id, entry.toJson());
      AppLogger.info('Schedule entry ${entry.id} updated on backend', tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync schedule entry ${entry.id} update: $e', tag: _tag);
    }
  }

  // ── Reset ─────────────────────────────────────────────────────────────

  Future<void> resetAll() async {
    await _storage.delete(HiveKeys.plannerSettings);
    await _storage.delete(HiveKeys.plannerOnboarded);
    await _storage.delete(HiveKeys.plannerSchedule);
    await _storage.delete(HiveKeys.plannerHistory);
    await _storage.delete(HiveKeys.plannerAdaptiveLearning);
    AppLogger.info('Planner data reset locally', tag: _tag);
  }
}
