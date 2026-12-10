/// Feature flags for the Smart Task Manager Pro app.
///
/// Flags here control which features are visible / active in the UI
/// without requiring code changes.  When the Django backend is ready,
/// simply flip the appropriate flags and the UI will adapt.
class FeatureFlags {
  FeatureFlags._();

  /// Show the AI Planner tab in the main navigation.
  static const bool showAiPlanner = true;

  /// Allow users to import tasks from external sources.
  static const bool allowTaskImport = true;

  /// Show statistics / productivity reports screen.
  static const bool showStatistics = true;

  /// Show backup & restore in settings.
  static const bool showBackupRestore = true;

  /// Enable habit tracking features.
  static const bool enableHabitTracking = true;

  /// Enable the collaboration features (future backend feature).
  static const bool enableCollaboration = false;

  /// Enable cloud sync (future backend feature).
  static const bool enableCloudSync = false;

  /// Show "beta" badge on experimental features.
  static const bool showBetaBadges = false;
}
