import '../models/schedule_entry_model.dart';
import '../models/planner_settings_model.dart';
import '../core/constants/hive_keys.dart';
import '../core/errors/logger.dart';
import 'storage_service.dart';

/// Statistics service for computing productivity metrics.
///
/// Extracted from [PlannerProvider] so that analytics logic is not
/// mixed with state management.  When the backend is ready, this
/// service can post statistics to the Django API.
class StatisticsService {
  static final StatisticsService _instance = StatisticsService._internal();
  factory StatisticsService() => _instance;
  StatisticsService._internal();

  static const String _tag = 'StatisticsService';
  final StorageService _storage = StorageService();

  // ── Daily Stats ───────────────────────────────────────────────────────

  /// Compute today's productivity stats from [schedule].
  Map<String, dynamic> getTodayStats(List<ScheduleEntryModel> schedule) {
    final tasksScheduled = schedule.where((e) => e.type == 'task').toList();
    final tasksCompleted = tasksScheduled.where((e) => e.isCompleted).toList();

    final focusMins = tasksCompleted.fold<int>(
        0, (sum, e) => sum + e.durationMinutes);
    final breakMins = schedule
        .where((e) => e.type == 'break' && e.startTime.isBefore(DateTime.now()))
        .fold<int>(0, (sum, e) => sum + e.durationMinutes);

    final totalHealth = schedule.where((e) => e.category == 'Health' || e.type == 'reminder').length;
    final completedHealth = schedule.where((e) => (e.category == 'Health' || e.type == 'reminder') && e.isCompleted).length;

    final waterMl = _getTodayWaterIntake();
    final completionRate = tasksScheduled.isEmpty ? 0.0 : tasksCompleted.length / tasksScheduled.length;
    final productivityScore = (completionRate * 100).round();
    final healthRate = totalHealth == 0 ? 0.5 : completedHealth / totalHealth;
    final healthScore = (healthRate * 100).round();

    return {
      'productivityScore': productivityScore,
      'tasksCompleted': tasksCompleted.length,
      'pendingTasks': tasksScheduled.length - tasksCompleted.length,
      'focusTime': focusMins,
      'breakTime': breakMins,
      'healthScore': healthScore,
      'waterIntake': waterMl,
      'sleepGoal': '7.5 Hours',
      'suggestions': _buildSuggestions(tasksScheduled, tasksCompleted, waterMl),
    };
  }

  List<String> _buildSuggestions(
    List<ScheduleEntryModel> scheduled,
    List<ScheduleEntryModel> completed,
    int waterMl,
  ) {
    return getDynamicInsights(scheduled + completed, null);
  }

  /// Generate dynamic AI coaching insights from schedule and history.
  List<String> getDynamicInsights(
    List<ScheduleEntryModel> schedule,
    PlannerSettingsModel? settings,
  ) {
    final insights = <String>[];
    final now = DateTime.now();

    final taskEntries = schedule.where((e) => e.type == 'task').toList();
    final completedTasks = taskEntries.where((e) => e.isCompleted).toList();
    final pendingTasks = taskEntries.where((e) => !e.isCompleted).toList();

    // Completion rate insight
    if (taskEntries.isNotEmpty) {
      final rate = completedTasks.length / taskEntries.length;
      if (rate >= 0.9) {
        insights.add('🏆 Outstanding! You\'ve completed ${(rate * 100).round()}% of today\'s tasks. Keep the momentum!');
      } else if (rate >= 0.7) {
        insights.add('✅ Great progress! You\'ve completed ${completedTasks.length} of ${taskEntries.length} tasks today.');
      } else if (rate < 0.4 && completedTasks.isNotEmpty) {
        insights.add('⚡ You still have ${pendingTasks.length} tasks remaining today. Focus on the most critical ones first.');
      }
    }

    // Peak time analysis
    final learningData = _storage.read<Map>(HiveKeys.plannerAdaptiveLearning);
    if (learningData != null) {
      final learning = Map<String, dynamic>.from(learningData);
      int morningTotal = 0, afternoonTotal = 0, eveningTotal = 0;
      for (final cat in ['study', 'work', 'personal', 'fitness']) {
        final d = learning['cat_$cat'];
        if (d == null) continue;
        final m = Map<String, dynamic>.from(d);
        morningTotal += (m['morning'] as int?) ?? 0;
        afternoonTotal += (m['afternoon'] as int?) ?? 0;
        eveningTotal += (m['evening'] as int?) ?? 0;
      }
      if (morningTotal > afternoonTotal && morningTotal > eveningTotal && morningTotal > 2) {
        insights.add('🌅 Data shows you focus best in the morning — schedule your hardest tasks before noon.');
      } else if (eveningTotal > morningTotal && eveningTotal > 2) {
        insights.add('🌙 You tend to be most productive in the evening. Front-load lighter tasks during the day.');
      } else if (afternoonTotal > morningTotal && afternoonTotal > 2) {
        insights.add('☀️ Your peak performance window is the afternoon — protect 1–3 PM for deep work.');
      }
    }

    // Water intake
    final waterMl = _getTodayWaterIntake();
    if (waterMl < 500 && now.hour > 10) {
      insights.add('💧 You\'ve only had ${waterMl}ml of water today. Dehydration cuts focus by up to 20%!');
    } else if (waterMl >= 2000) {
      insights.add('💧 Excellent hydration today! You\'ve hit your 2L water goal.');
    }

    // Exercise
    final hasExercise = schedule.any((e) => e.category == 'Fitness' && e.isCompleted);
    final exerciseScheduled = schedule.any((e) => e.category == 'Fitness');
    if (!hasExercise && now.hour > 18) {
      insights.add('🏃 No exercise logged today. Even a 10-minute walk can boost your energy and mood significantly.');
    } else if (hasExercise) {
      insights.add('💪 You completed your exercise today! Physical activity boosts brain function for hours afterward.');
    } else if (exerciseScheduled) {
      insights.add('💪 Your workout is scheduled — make sure to complete it for maximum productivity benefits!');
    }

    // Workload balance
    final eveningTasks = pendingTasks.where((e) => e.startTime.hour >= 19).length;
    if (eveningTasks > 3) {
      insights.add('⚠️ You have $eveningTasks tasks after 7 PM. Overloading evenings affects sleep quality.');
    }

    // Morning momentum
    final morningCompleted = completedTasks.where((e) => e.startTime.hour < 12).length;
    if (morningCompleted >= 3 && now.hour < 14) {
      insights.add('🚀 Amazing morning momentum! You\'ve already completed $morningCompleted tasks before noon.');
    }

    // History-based delay patterns
    if (learningData != null) {
      final learning = Map<String, dynamic>.from(learningData);
      for (final kw in ['gym', 'workout', 'breakfast', 'meditation']) {
        final count = (learning['delay_$kw'] as int?) ?? 0;
        if (count >= 3) {
          insights.add('📊 AI noticed you frequently delay $kw tasks. Consider scheduling them earlier in your day.');
          break;
        }
      }
    }

    // Tomorrow's load preview
    if (now.hour >= 18 && pendingTasks.length > 4) {
      insights.add('📅 With ${pendingTasks.length} tasks still pending, tomorrow may be heavy. Use "Regenerate" to rebalance.');
    }

    // Default fallback insight
    if (insights.isEmpty) {
      insights.add('🎯 Your schedule looks balanced today. Stay focused on one task at a time for best results!');
    }

    return insights.take(6).toList();
  }

  // ── Weekly Chart Data ─────────────────────────────────────────────────

  Map<String, List<double>> getWeeklyChartData() {
    final historyData = _storage.readOrDefault<Map>(HiveKeys.plannerHistory, <String, dynamic>{});
    final now = DateTime.now();

    final completedList = <double>[];
    final sleepList = <double>[];
    final waterList = <double>[];
    final productivityTrend = <double>[];

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = date.toIso8601String().substring(0, 10);
      final legacyKey = DateTime(date.year, date.month, date.day).toIso8601String();
      final stats = historyData[dateKey] ?? historyData[legacyKey] ?? {};

      completedList.add(((stats['completedTasks'] ?? 0) as num).toDouble());
      sleepList.add((((stats['sleepMinutes'] ?? 450) as num) / 60.0));
      waterList.add((((stats['waterIntake'] ?? 0) as num) / 1000.0));
      final score = ((stats['completedTasks'] ?? 0) as num) > 0 ? 80.0 : 0.0;
      productivityTrend.add(score);
    }

    return {
      'completed': completedList,
      'sleep': sleepList,
      'water': waterList,
      'productivity': productivityTrend,
    };
  }

  // ── Water Intake ──────────────────────────────────────────────────────

  int _getTodayWaterIntake() {
    final historyData = _storage.readOrDefault<Map>(HiveKeys.plannerHistory, <String, dynamic>{});
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final dayStats = historyData[todayStr] ?? {};
    return ((dayStats['waterIntake'] ?? 0) as num).toInt();
  }

  Future<void> incrementWaterIntake() async {
    final historyData = Map<String, dynamic>.from(
      _storage.readOrDefault<Map>(HiveKeys.plannerHistory, <String, dynamic>{}));
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final dayStats = Map<String, dynamic>.from(historyData[todayStr] ?? {});
    dayStats['waterIntake'] = ((dayStats['waterIntake'] ?? 0) as int) + 250;
    historyData[todayStr] = dayStats;
    await _storage.write(HiveKeys.plannerHistory, historyData);
  }

  // ── Task Analytics Recording ──────────────────────────────────────────

  Future<void> recordCompletedTask(ScheduleEntryModel entry) async {
    try {
      final historyData = Map<String, dynamic>.from(
        _storage.readOrDefault<Map>(HiveKeys.plannerHistory, <String, dynamic>{}));
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final dayStats = Map<String, dynamic>.from(historyData[todayStr] ?? {
        'completedTasks': 0,
        'totalTasks': 0,
        'focusMinutes': 0,
        'waterIntake': 0,
        'exerciseMinutes': 0,
        'sleepMinutes': 480,
      });

      dayStats['completedTasks'] = ((dayStats['completedTasks'] ?? 0) as int) + 1;
      dayStats['focusMinutes'] = ((dayStats['focusMinutes'] ?? 0) as int) + entry.durationMinutes;

      historyData[todayStr] = dayStats;
      await _storage.write(HiveKeys.plannerHistory, historyData);
    } catch (e) {
      AppLogger.warning('Failed to record completed task: $e', tag: _tag);
    }
  }

  // ── Adaptive Learning ─────────────────────────────────────────────────

  Future<void> recordTaskCompletionPattern(
      String category, String title, int durationMinutes) async {
    try {
      final now = DateTime.now();
      final learningData = Map<String, dynamic>.from(
        _storage.readOrDefault<Map>(HiveKeys.plannerAdaptiveLearning, <String, dynamic>{}));

      final hour = now.hour;
      final timeBlock = hour < 12 ? 'morning' : (hour < 17 ? 'afternoon' : 'evening');
      final catKey = 'cat_${category.toLowerCase()}';
      final catData = Map<String, dynamic>.from(learningData[catKey] ?? {
        'morning': 0, 'afternoon': 0, 'evening': 0,
        'avgDuration': durationMinutes, 'completions': 0,
      });

      catData[timeBlock] = ((catData[timeBlock] as int?) ?? 0) + 1;
      catData['completions'] = ((catData['completions'] as int?) ?? 0) + 1;
      final completions = catData['completions'] as int;
      final oldAvg = (catData['avgDuration'] as num).toDouble();
      catData['avgDuration'] = ((oldAvg * (completions - 1)) + durationMinutes) / completions;
      catData['lastCompleted'] = now.toIso8601String();
      learningData[catKey] = catData;

      const delayKeywords = ['gym', 'workout', 'exercise', 'breakfast', 'meditation'];
      final titleLower = title.toLowerCase();
      for (final kw in delayKeywords) {
        if (titleLower.contains(kw)) {
          learningData['delay_$kw'] = ((learningData['delay_$kw'] as int?) ?? 0) + 1;
        }
      }

      await _storage.write(HiveKeys.plannerAdaptiveLearning, learningData);
    } catch (e) {
      AppLogger.warning('Failed to record learning data: $e', tag: _tag);
    }
  }

  List<String> getHabitInsights() {
    final learningData = _storage.read<Map>(HiveKeys.plannerAdaptiveLearning);
    if (learningData == null) return [];

    final learning = Map<String, dynamic>.from(learningData);
    final insights = <String>[];

    for (final category in ['Study', 'Work', 'Personal', 'Fitness', 'General']) {
      final catData = learning['cat_${category.toLowerCase()}'];
      if (catData == null) continue;
      final m = Map<String, dynamic>.from(catData);
      final morning = (m['morning'] as int?) ?? 0;
      final afternoon = (m['afternoon'] as int?) ?? 0;
      final evening = (m['evening'] as int?) ?? 0;
      final maxVal = [morning, afternoon, evening].reduce((a, b) => a > b ? a : b);
      if (maxVal > 0) {
        final best = morning == maxVal ? 'morning' : (afternoon == maxVal ? 'afternoon' : 'evening');
        insights.add('You do $category tasks best in the $best.');
      }
    }

    for (final kw in ['gym', 'workout', 'breakfast']) {
      final count = (learning['delay_$kw'] as int?) ?? 0;
      if (count >= 3) insights.add('AI noticed you often delay $kw tasks.');
    }

    return insights;
  }

  String getLearnedPeakTime(PlannerSettingsModel settings) {
    final learningData = _storage.read<Map>(HiveKeys.plannerAdaptiveLearning);
    if (learningData == null) return settings.peakProductivity;

    final learning = Map<String, dynamic>.from(learningData);
    int morning = 0, afternoon = 0, evening = 0;

    for (final cat in ['study', 'work', 'personal', 'fitness', 'general']) {
      final catData = learning['cat_$cat'];
      if (catData == null) continue;
      final m = Map<String, dynamic>.from(catData);
      morning += (m['morning'] as int?) ?? 0;
      afternoon += (m['afternoon'] as int?) ?? 0;
      evening += (m['evening'] as int?) ?? 0;
    }

    if (morning > afternoon && morning > evening) return 'Morning';
    if (evening > morning && evening > afternoon) return 'Evening';
    if (afternoon > 0) return 'Afternoon';
    return settings.peakProductivity;
  }
}
