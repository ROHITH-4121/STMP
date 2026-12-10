import 'package:intl/intl.dart';

/// Date and time formatting utilities.
///
/// Centralises formatting logic that was previously duplicated in
/// [TaskCard], [AddTaskScreen], and various planner screens.
class AppDateUtils {
  AppDateUtils._();

  // ── Formatting ────────────────────────────────────────────────────────

  /// Format a [DateTime] using the user's preferred [timeFormat] ('12' or '24').
  static String formatTime(DateTime dt, {String timeFormat = '12'}) {
    final pattern = timeFormat == '24' ? 'HH:mm' : 'h:mm a';
    return DateFormat(pattern).format(dt);
  }

  /// Format a [DateTime] using the user's preferred [dateFormat].
  static String formatDate(DateTime dt, {String dateFormat = 'MM/dd/yyyy'}) {
    return DateFormat(dateFormat).format(dt);
  }

  /// Format a [DateTime] for task cards: "Jan 5, 3:00 PM".
  static String formatTaskCard(DateTime dt) =>
      DateFormat('MMM d, h:mm a').format(dt);

  /// Format a [DateTime] for backup filenames: "20240105_143000".
  static String formatBackupTimestamp(DateTime dt) =>
      DateFormat('yyyyMMdd_HHmmss').format(dt);

  /// Format a [DateTime] for human-readable backup display: "Jan 05, 2024 — 02:30 PM".
  static String formatBackupDisplay(DateTime dt) =>
      DateFormat('MMM dd, yyyy — hh:mm a').format(dt);

  // ── Relative ──────────────────────────────────────────────────────────

  /// Returns a relative label like "Today", "Tomorrow", "In 3 days", or "Overdue".
  static String relativeLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = target.difference(today).inDays;

    if (diff < 0) return 'Overdue';
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff <= 7) return 'In $diff days';
    return formatDate(dt);
  }

  /// Returns true if [dt] is in the past.
  static bool isOverdue(DateTime dt) => dt.isBefore(DateTime.now());

  /// Returns true if [dt] falls on today.
  static bool isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  // ── Time-of-day parsing ───────────────────────────────────────────────

  /// Parse a "HH:mm" string into a [DateTime] on the given [relativeDate].
  static DateTime parseTimeOfDay(String timeStr, DateTime relativeDate) {
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(relativeDate.year, relativeDate.month, relativeDate.day, hour, minute);
  }

  /// Returns "HH:mm" representation of [dt].
  static String toTimeString(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
