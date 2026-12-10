import '../models/task_model.dart';
import '../services/statistics_service.dart';

/// Recommendation engine for smart task advice and productivity insights.
class RecommendationEngine {
  final StatisticsService _statisticsService = StatisticsService();

  RecommendationEngine();

  /// Gets smart suggestion string based on task list, deadlines, urgency, and workload.
  String getSmartSuggestion(List<Task> tasks) {
    if (tasks.isEmpty) return "Add some tasks to get AI suggestions!";

    final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
    if (pendingTasks.isEmpty) return "🎉 You're completely caught up! Take a well-deserved break or plan ahead.";

    final now = DateTime.now();

    // Check for overdue tasks
    final overdueTasks = pendingTasks
        .where((t) => t.dueDate.isBefore(now))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (overdueTasks.isNotEmpty) {
      final mostOverdue = overdueTasks.first;
      return "⚠️ Overdue Alert: \"${mostOverdue.title}\" is past due. Clearing this first will relieve stress and keep your streak alive!";
    }

    // Check for tasks due today
    final dueToday = pendingTasks.where((t) {
      return t.dueDate.year == now.year &&
          t.dueDate.month == now.month &&
          t.dueDate.day == now.day;
    }).toList();

    if (dueToday.isNotEmpty) {
      // Prioritize high priority due today
      final highToday = dueToday.where((t) => t.priority == 'High').toList();
      if (highToday.isNotEmpty) {
        return "🎯 Urgent Today: Prioritize \"${highToday.first.title}\" (${highToday.first.priority} priority) before today's cutoff.";
      }
      return "📅 Due Today: You have ${dueToday.length} task${dueToday.length > 1 ? 's' : ''} scheduled for today. Start with \"${dueToday.first.title}\".";
    }

    // Sort pending tasks by priority then deadline
    pendingTasks.sort((a, b) {
      if (a.priority == b.priority) {
        return a.dueDate.compareTo(b.dueDate);
      }
      if (a.priority == 'High') return -1;
      if (b.priority == 'High') return 1;
      if (a.priority == 'Medium') return -1;
      return 1;
    });

    final topTask = pendingTasks.first;
    final hour = now.hour;

    if (hour < 12) {
      return "🌅 Morning Energy: Tackle \"${topTask.title}\" (${topTask.priority} priority) now while your mental energy is at its peak.";
    } else if (hour < 17) {
      return "⚡ Afternoon Focus: Keep up momentum by conquering \"${topTask.title}\". Break it into 25-minute Pomodoro sprints!";
    } else {
      return "🌙 Evening Wrap-up: Finish \"${topTask.title}\" today so tomorrow starts with a clean slate.";
    }
  }

  /// Gets personalized habit insights based on user task completion history.
  List<String> getHabitInsights() {
    return _statisticsService.getHabitInsights();
  }
}
