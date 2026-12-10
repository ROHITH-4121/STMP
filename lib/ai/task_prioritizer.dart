import '../models/task_model.dart';
import '../models/planner_settings_model.dart';

/// Advanced AI Task Prioritizer using 7-factor weighted scoring.
///
/// Factors:
///  1. Deadline urgency    — exponential decay based on days remaining
///  2. Priority label      — Critical=10, High=7, Medium=4, Low=1
///  3. Category weight     — boosted if category aligns with selected goals
///  4. Difficulty          — high difficulty → schedule in peak hours
///  5. Estimated duration  — longer tasks need better time slots
///  6. Completion pattern  — recurring tasks that are often delayed get lower score
///  7. Recency bonus       — recently created tasks get a freshness boost
class TaskPrioritizer {
  const TaskPrioritizer();

  static const Map<String, double> _priorityWeights = {
    'Critical': 10.0,
    'High': 7.0,
    'Medium': 4.0,
    'Low': 1.0,
  };

  static const Map<String, double> _difficultyWeights = {
    'Critical': 1.5,
    'High': 1.3,
    'Medium': 1.0,
    'Low': 0.8,
  };

  static const Map<String, List<String>> _goalCategoryMap = {
    'Learn Programming': ['Study', 'Work'],
    'Improve Coding': ['Study', 'Work'],
    'Learn AI': ['Study'],
    'Prepare for Exams': ['Study'],
    'Gym': ['Fitness', 'Health'],
    'Weight Loss': ['Fitness', 'Health'],
    'Gain Muscle': ['Fitness'],
    'Reading': ['Personal'],
    'Meditation': ['Personal', 'Health'],
    'Personal Projects': ['Work', 'Personal'],
    'Reduce Screen Time': ['Health', 'Personal'],
    'Improve Sleep': ['Health'],
  };

  /// Returns a priority score from 0..100 for the given task.
  double computeScore(
    Task task, {
    PlannerSettingsModel? settings,
    Map<String, int>? completionHistory,
  }) {
    double score = 0;

    // ── 1. Deadline Urgency (max 30 points) ──────────────────────────────
    final daysLeft = task.dueDate.difference(DateTime.now()).inHours / 24.0;
    double deadlineScore;
    if (daysLeft <= 0) {
      deadlineScore = 30.0; // overdue
    } else if (daysLeft <= 1) {
      deadlineScore = 28.0;
    } else if (daysLeft <= 3) {
      deadlineScore = 22.0;
    } else if (daysLeft <= 7) {
      deadlineScore = 15.0 * (1 - (daysLeft - 3) / 4);
    } else if (daysLeft <= 14) {
      deadlineScore = 8.0;
    } else {
      deadlineScore = 2.0;
    }
    score += deadlineScore;

    // ── 2. Priority Label (max 20 points) ────────────────────────────────
    final priorityScore = (_priorityWeights[task.priority] ?? 4.0) * 2.0;
    score += priorityScore;

    // ── 3. Category/Goal Alignment (max 15 points) ───────────────────────
    if (settings != null) {
      double goalBoost = 0;
      for (final goal in settings.goals) {
        final targetCategories = _goalCategoryMap[goal] ?? [];
        if (targetCategories.contains(task.category)) {
          goalBoost = 15.0;
          break;
        }
      }
      score += goalBoost;
    }

    // ── 4. Difficulty — Peak Hour Placement (max 10 points) ──────────────
    final diffMultiplier = _difficultyWeights[task.priority] ?? 1.0;
    score += (10.0 * diffMultiplier).clamp(0, 10);

    // ── 5. Estimated Duration Impact (max 10 points) ─────────────────────
    // Longer tasks have more impact and need premium scheduling
    final desc = task.description.toLowerCase();
    int estimatedMinutes = 45;
    final durMatch = RegExp(r'(\d+)\s*min').firstMatch(desc);
    if (durMatch != null) {
      estimatedMinutes = int.tryParse(durMatch.group(1) ?? '45') ?? 45;
    }
    final durationScore = (estimatedMinutes / 120.0).clamp(0, 1) * 10;
    score += durationScore;

    // ── 6. Completion Pattern (max 10 points) ────────────────────────────
    // Frequently delayed tasks lose score priority
    if (completionHistory != null) {
      final delayCount = completionHistory[task.id] ?? 0;
      final penaltyScore = (delayCount * 2.0).clamp(0, 8);
      score -= penaltyScore;
    }

    // ── 7. Recency Bonus (max 5 points) ──────────────────────────────────
    final age = DateTime.now().difference(task.createdAt).inDays;
    if (age <= 1) {
      score += 5;
    } else if (age <= 3) {
      score += 3;
    } else if (age <= 7) {
      score += 1;
    }

    return score.clamp(0, 100);
  }

  /// Sort tasks by AI priority score descending.
  List<Task> sortByPriority(
    List<Task> tasks, {
    PlannerSettingsModel? settings,
    Map<String, int>? completionHistory,
  }) {
    final scored = tasks.map((t) => MapEntry(t, computeScore(t, settings: settings, completionHistory: completionHistory))).toList();
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.map((e) => e.key).toList();
  }

  /// Classify task into Critical / High / Medium / Low AI bucket.
  String classifyTask(Task task, {PlannerSettingsModel? settings}) {
    final score = computeScore(task, settings: settings);
    if (score >= 70) {
      return 'Critical';
    }
    if (score >= 50) {
      return 'High';
    }
    if (score >= 30) {
      return 'Medium';
    }
    return 'Low';
  }

  /// Suggests a priority based on keyword analysis of task title and description.
  String suggestPriority(String title, String description) {
    final combined = '$title $description'.toLowerCase();
    if (combined.contains('urgent') ||
        combined.contains('asap') ||
        combined.contains('critical') ||
        combined.contains('exam') ||
        combined.contains('deadline') ||
        combined.contains('important') ||
        combined.contains('submit') ||
        combined.contains('meeting') ||
        combined.contains('interview') ||
        combined.contains('presentation')) {
      return 'High';
    }
    if (combined.contains('low') ||
        combined.contains('someday') ||
        combined.contains('backlog') ||
        combined.contains('casual')) {
      return 'Low';
    }
    return 'Medium';
  }

  /// Suggests a deadline date based on title keywords (e.g. "today", "tomorrow").
  DateTime suggestDeadline(String title) {
    final lower = title.toLowerCase();
    final now = DateTime.now();
    if (lower.contains('today')) {
      return DateTime(now.year, now.month, now.day, 18, 0);
    }
    if (lower.contains('tomorrow')) {
      return now.add(const Duration(days: 1));
    }
    if (lower.contains('next week')) {
      return now.add(const Duration(days: 7));
    }
    if (lower.contains('weekend')) {
      final daysToSat = DateTime.saturday - now.weekday;
      return now.add(Duration(days: daysToSat > 0 ? daysToSat : 7 + daysToSat));
    }
    // Default: tomorrow same time
    return now.add(const Duration(days: 1));
  }
}
