/// Named route constants for the application.
///
/// Centralises navigation route names so they are never hardcoded as strings
/// in individual screens.  When the app migrates to GoRouter or AutoRoute,
/// only this file needs updating.
class RouteNames {
  RouteNames._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String main = '/main';
  static const String home = '/home';
  static const String taskList = '/tasks';
  static const String addTask = '/tasks/add';
  static const String editTask = '/tasks/edit';
  static const String dashboard = '/dashboard';
  static const String ai = '/ai';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String themeSettings = '/settings/theme';
  static const String voiceSettings = '/settings/voice';
  static const String backup = '/settings/backup';
  static const String plannerOnboarding = '/planner/onboarding';
  static const String plannerDashboard = '/planner/dashboard';
  static const String plannerFocus = '/planner/focus';
  static const String plannerReports = '/planner/reports';
  static const String plannerSettings = '/planner/settings';
}
