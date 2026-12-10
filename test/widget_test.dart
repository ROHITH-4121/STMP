import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smart_task_manager_pro/models/task_model.dart';
import 'package:smart_task_manager_pro/models/planner_settings_model.dart';
import 'package:smart_task_manager_pro/models/schedule_entry_model.dart';
import 'package:smart_task_manager_pro/ai/recommendation_engine.dart';
import 'package:smart_task_manager_pro/ai/schedule_generator.dart';
import 'package:smart_task_manager_pro/ai/task_prioritizer.dart';
import 'package:smart_task_manager_pro/api/api_exception.dart';
import 'package:smart_task_manager_pro/core/constants/app_constants.dart';
import 'package:smart_task_manager_pro/core/constants/hive_keys.dart';
import 'package:smart_task_manager_pro/services/statistics_service.dart';

void main() {
  group('Smart Task Manager Pro Smoke Tests', () {
    test('Task creation and fields check', () {
      final task = Task(
        id: '1',
        title: 'Complete Project',
        createdAt: DateTime.now(),
        dueDate: DateTime.now().add(const Duration(days: 1)),
        priority: 'High',
        category: 'Work',
      );

      expect(task.title, 'Complete Project');
      expect(task.priority, 'High');
      expect(task.isCompleted, false);
    });

    test('RecommendationEngine handles empty list', () {
      final engine = RecommendationEngine();
      final suggestion = engine.getSmartSuggestion([]);
      expect(suggestion, contains('Add some tasks'));
    });

    test('RecommendationEngine detects overdue tasks', () {
      final engine = RecommendationEngine();
      final overdueTask = Task(
        id: 'overdue-1',
        title: 'Pay bills',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        dueDate: DateTime.now().subtract(const Duration(days: 2)),
        priority: 'High',
        category: 'Personal',
      );

      final suggestion = engine.getSmartSuggestion([overdueTask]);
      expect(suggestion, contains('Overdue Alert'));
      expect(suggestion, contains('Pay bills'));
    });

    test('PlannerSettingsModel goals list is mutable by default', () {
      final settings = PlannerSettingsModel();
      expect(() => settings.goals.add('Learn AI'), returnsNormally);
      expect(settings.goals, contains('Learn AI'));
      expect(() => settings.goals.remove('Learn AI'), returnsNormally);
      expect(settings.goals, isEmpty);
    });

    test('TaskPrioritizer.suggestPriority only returns supported priorities', () {
      const prioritizer = TaskPrioritizer();
      final urgent = prioritizer.suggestPriority('Urgent exam deadline', '');
      final normal = prioritizer.suggestPriority('Read notes', '');
      final low = prioritizer.suggestPriority('Casual movie night', '');

      expect(AppConstants.priorities, contains(urgent));
      expect(urgent, 'High');
      expect(AppConstants.priorities, contains(normal));
      expect(AppConstants.priorities, contains(low));
    });

    test('ScheduleGenerator respects targetDate for calendar days', () {
      const generator = ScheduleGenerator();
      final target = DateTime(2026, 12, 15);
      final result = generator.generateSchedule(
        settings: PlannerSettingsModel(),
        allTasks: [],
        currentSchedule: [],
        targetDate: target,
      );

      expect(result.schedule, isNotEmpty);
      expect(result.schedule.first.startTime.year, 2026);
      expect(result.schedule.first.startTime.month, 12);
      expect(result.schedule.first.startTime.day, 15);
    });

    test('ApiException.fromStatusCode extracts nested error message', () {
      final ex = ApiException.fromStatusCode(
        400,
        body: {
          'success': false,
          'error': {
            'code': 'bad_request',
            'message': 'Current password is incorrect.',
          },
        },
      );

      expect(ex.statusCode, 400);
      expect(ex.message, 'Current password is incorrect.');
    });
  });

  group('StatisticsService weekly history lookup', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('stm_test_hive_');
      Hive.init(tempDir.path);
      await Hive.openBox(HiveKeys.settingsBox);
    });

    tearDownAll(() async {
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('getWeeklyChartData reads entries recorded for today', () async {
      final stats = StatisticsService();
      await stats.incrementWaterIntake();
      await stats.recordCompletedTask(ScheduleEntryModel(
        id: 'entry-1',
        title: 'Focus block',
        startTime: DateTime.now(),
        endTime: DateTime.now().add(const Duration(minutes: 30)),
        category: 'Work',
        type: 'task',
      ));

      final weekly = stats.getWeeklyChartData();
      expect(weekly['completed']!.last, 1.0);
      expect(weekly['water']!.last, 0.25);
    });
  });
}
