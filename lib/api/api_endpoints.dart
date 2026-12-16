import '../core/config/app_config.dart';

/// All Django REST API endpoint paths.
///
/// Endpoints are expressed as path segments relative to [AppConfig.apiBaseUrl].
/// When the backend is ready, map these to your actual Django URL patterns.
class ApiEndpoints {
  ApiEndpoints._();

  // ── Auth ──────────────────────────────────────────────────────────────
  static const String login = '/auth/login/';
  static const String googleLogin = '/auth/google/';
  static const String logout = '/auth/logout/';
  static const String register = '/auth/register/';
  static const String refreshToken = '/auth/token/refresh/';
  static const String changePassword = '/auth/password/change/';
  static const String forgotPassword = '/auth/password/reset/';
  static const String confirmPasswordReset = '/auth/password/reset/confirm/';
  static const String deleteAccount = '/auth/delete/';

  // ── Profile ───────────────────────────────────────────────────────────
  static const String profile = '/profile/';
  static const String profilePicture = '/profile/picture/';
  static const String preferences = '/profile/preferences/';

  // ── Tasks ─────────────────────────────────────────────────────────────
  static const String tasks = '/tasks/';
  static String taskDetail(String id) => '/tasks/$id/';
  static const String tasksBulk = '/tasks/bulk/';

  // ── Planner / Schedule ────────────────────────────────────────────────
  static const String plannerSettings = '/planner/settings/';
  static const String generateSchedule = '/planner/generate/';
  static const String regenerateSchedule = '/planner/regenerate/';
  static const String plannerInsights = '/planner/insights/';
  static const String schedule = '/planner/schedule/';
  static String scheduleEntry(String id) => '/planner/schedule/$id/';

  // ── Statistics ────────────────────────────────────────────────────────
  static const String stats = '/statistics/';
  static const String statsToday = '/statistics/today/';
  static const String statsWeekly = '/statistics/weekly/';

  // ── Notifications ─────────────────────────────────────────────────────
  static const String notifications = '/notifications/';
  static const String fcmToken = '/notifications/fcm-token/';

  // ── Settings ──────────────────────────────────────────────────────────
  static const String appSettings = '/settings/';

  // ── Helper ───────────────────────────────────────────────────────────

  /// Constructs a full URL by combining [AppConfig.apiBaseUrl] with [path].
  static String url(String path) => '${AppConfig.apiBaseUrl}$path';
}
