import 'package:flutter/foundation.dart';

/// Severity levels for application logs.
enum LogLevel { debug, info, warning, error }

/// Centralised application logger.
///
/// In development mode, logs are printed to the console.
/// In production, replace the [_output] method with a real logging
/// backend (e.g., Sentry, Firebase Crashlytics, or a custom API endpoint).
class AppLogger {
  AppLogger._();

  static bool _enabled = true;

  /// Disable all logging (e.g., in production builds where logs are sent
  /// to a remote service instead of the console).
  static void disable() => _enabled = false;

  // ── Public API ────────────────────────────────────────────────────────

  static void debug(String message, {String? tag}) =>
      _output(LogLevel.debug, message, tag: tag);

  static void info(String message, {String? tag}) =>
      _output(LogLevel.info, message, tag: tag);

  static void warning(String message, {String? tag}) =>
      _output(LogLevel.warning, message, tag: tag);

  static void error(String message, {Object? exception, StackTrace? stackTrace, String? tag}) {
    _output(LogLevel.error, message, tag: tag);
    if (exception != null) _output(LogLevel.error, 'Exception: $exception', tag: tag);
    if (stackTrace != null && kDebugMode) {
      debugPrint('StackTrace:\n$stackTrace');
    }
  }

  // ── Internal ──────────────────────────────────────────────────────────

  static void _output(LogLevel level, String message, {String? tag}) {
    if (!_enabled) return;

    final prefix = _levelPrefix(level);
    final tagStr = tag != null ? '[$tag] ' : '';
    final timestamp = DateTime.now().toIso8601String().substring(11, 19); // HH:mm:ss
    debugPrint('$prefix [$timestamp] $tagStr$message');
  }

  static String _levelPrefix(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return '🔵 DEBUG';
      case LogLevel.info:
        return '🟢 INFO ';
      case LogLevel.warning:
        return '🟡 WARN ';
      case LogLevel.error:
        return '🔴 ERROR';
    }
  }
}
