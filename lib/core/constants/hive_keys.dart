/// Type-safe constants for every Hive box key used in the app.
///
/// Use these constants instead of raw strings when reading/writing to Hive.
/// This prevents typos and makes it easy to audit all persisted data.
class HiveKeys {
  HiveKeys._();

  // ── Box names ─────────────────────────────────────────────────────────
  static const String settingsBox = 'settings';
  static const String tasksBox = 'tasks';
  static const String legacyTasksMigrated = 'legacyTasksMigrated';

  /// Returns the per-user task box name for the given email.
  static String userTaskBox(String email) =>
      'tasks_${email.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}';

  // ── Auth ──────────────────────────────────────────────────────────────
  static const String isAuthenticated = 'isAuthenticated';
  static const String userName = 'userName';
  static const String userEmail = 'userEmail';
  static const String profilePicturePath = 'profilePicturePath';

  /// Per-email user name key.
  static String userNameForEmail(String email) => 'userName_$email';

  /// Per-email profile picture key.
  static String profilePicForEmail(String email) => 'profilePicturePath_$email';

  // ── Profile / Regional ────────────────────────────────────────────────
  static const String timeFormat = 'timeFormat';
  static const String dateFormat = 'dateFormat';
  static const String weekStartsOn = 'weekStartsOn';
  static const String timezone = 'timezone';
  static const String language = 'language';

  // ── Theme ─────────────────────────────────────────────────────────────
  static const String brightnessModeIndex = 'brightnessModeIndex';
  static const String colorThemeIndex = 'colorThemeIndex';
  static const String fontSize = 'fontSize';
  static const String cornerRadius = 'cornerRadius';
  static const String animationSpeed = 'animationSpeed';
  static const String compactMode = 'compactMode';
  static const String gridView = 'gridView';

  // ── Notifications ─────────────────────────────────────────────────────
  static const String notificationsEnabled = 'notificationsEnabled';
  static const String vibrationEnabled = 'vibrationEnabled';
  static const String snoozeMinutes = 'snoozeMinutes';

  // ── Voice ─────────────────────────────────────────────────────────────
  static const String voiceEnabled = 'voice_enabled';
  static const String voiceGender = 'voice_gender';
  static const String voiceRate = 'voice_rate';
  static const String voicePitch = 'voice_pitch';
  static const String voiceVolume = 'voice_volume';

  // ── AI Settings ───────────────────────────────────────────────────────
  static const String aiAutoSchedule = 'ai_autoSchedule';
  static const String aiAutoPrioritize = 'ai_autoPrioritize';
  static const String aiSmartNotifications = 'ai_smartNotifications';
  static const String aiPersonality = 'ai_personality';
  static const String aiSuggestionLevel = 'ai_suggestionLevel';

  // ── Planner ───────────────────────────────────────────────────────────
  static const String plannerOnboarded = 'planner_onboarded';
  static const String plannerSettings = 'planner_settings';
  static const String plannerSchedule = 'planner_schedule';
  static const String plannerHistory = 'planner_history';
  static const String plannerAdaptiveLearning = 'planner_adaptive_learning';

  // ── App State ─────────────────────────────────────────────────────────
  static const String firstTime = 'firstTime';

  /// Per-user sample tasks flag key.
  static String sampleTasksAdded(String email) => 'sampleTasksAdded_$email';

  // ── Backup ────────────────────────────────────────────────────────────
  static const String lastBackupTime = 'lastBackupTime';
  static const String lastBackupSize = 'lastBackupSize';
  static const String autoBackupEnabled = 'autoBackupEnabled';
}
