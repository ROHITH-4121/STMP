import '../constants/app_constants.dart';

/// Priority-related utilities.
///
/// Centralises priority color logic, sorting weights, and display helpers
/// that were previously duplicated across [AIHelper], [TaskProvider], and
/// [PlannerProvider].
class PriorityUtils {
  PriorityUtils._();

  /// Returns a numeric sort weight for [priority] (higher = more urgent).
  static int weight(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return 4;
      case 'high':
        return 3;
      case 'medium':
        return 2;
      case 'low':
        return 1;
      default:
        return 2;
    }
  }

  /// Returns a sort index where 0 = highest priority (for ascending sort).
  static int sortIndex(String priority) {
    const map = {
      AppConstants.priorityHigh: 0,
      AppConstants.priorityMedium: 1,
      AppConstants.priorityLow: 2,
    };
    return map[priority] ?? 1;
  }

  /// True if [priority] is considered high urgency.
  static bool isHighUrgency(String priority) =>
      priority == AppConstants.priorityHigh;

  /// Returns the label to display in the UI (capitalised).
  static String displayLabel(String priority) => priority;
}
