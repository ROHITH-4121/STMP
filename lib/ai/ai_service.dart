import '../models/task_model.dart';
import '../models/planner_settings_model.dart';
import '../models/schedule_entry_model.dart';
import 'task_prioritizer.dart';
import 'schedule_generator.dart';
import 'recommendation_engine.dart';

/// Facade for all AI module functionality.
///
/// Encapsulates task prioritization, schedule generation, and recommendation engines.
/// Keeps UI and providers decoupled from individual AI algorithms.
class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  final TaskPrioritizer prioritizer = const TaskPrioritizer();
  final ScheduleGenerator scheduleGenerator = const ScheduleGenerator();
  final RecommendationEngine recommendationEngine = RecommendationEngine();

  String suggestPriority(String title, String description) =>
      prioritizer.suggestPriority(title, description);

  DateTime suggestDeadline(String title) =>
      prioritizer.suggestDeadline(title);

  String getSmartSuggestion(List<Task> tasks) =>
      recommendationEngine.getSmartSuggestion(tasks);

  List<String> getHabitInsights() =>
      recommendationEngine.getHabitInsights();

  ScheduleResult generateSchedule({
    required PlannerSettingsModel settings,
    required List<Task> allTasks,
    required List<ScheduleEntryModel> currentSchedule,
    DateTime? targetDate,
  }) {
    return scheduleGenerator.generateSchedule(
      settings: settings,
      allTasks: allTasks,
      currentSchedule: currentSchedule,
      targetDate: targetDate,
    );
  }
}
