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
import 'package:smart_task_manager_pro/repositories/task_repository.dart';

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

    test('TaskPrioritizer.suggestPriority only returns supported priorities',
        () {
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

    test('ScheduleGenerator keeps tasks outside configured work hours', () {
      const generator = ScheduleGenerator();
      final target = DateTime(2026, 12, 15); // Tuesday
      final settings = PlannerSettingsModel(
        wakeUpTime: '06:00',
        leaveTime: '08:00',
        returnTime: '15:30',
        workMode: 'Home',
        commuteMinutes: 0,
        workingDays: [DateTime.tuesday],
      );
      final task = Task(
        id: 'work-window-task',
        title: 'Review report',
        createdAt: target,
        dueDate: DateTime(2026, 12, 15, 20),
      );

      final result = generator.generateSchedule(
        settings: settings,
        allTasks: [task, task],
        currentSchedule: [],
        targetDate: target,
      );

      final scheduled =
          result.schedule.where((entry) => entry.taskId == task.id).toList();
      expect(scheduled, hasLength(1));
      expect(
          scheduled.single.startTime.isBefore(DateTime(2026, 12, 15, 15, 30)),
          isFalse);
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
      Hive.registerAdapter(TaskAdapter());
      await Hive.openBox(HiveKeys.settingsBox);
      await Hive.openBox<Task>(HiveKeys.tasksBox);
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

    test('task data migrates once and remains isolated by account email',
        () async {
      final legacy = Hive.box<Task>(HiveKeys.tasksBox);
      await legacy.clear();
      await Hive.box(HiveKeys.settingsBox)
          .put(HiveKeys.legacyTasksMigrated, false);
      await legacy.put(
        'legacy-task',
        Task(
          id: 'legacy-task',
          title: 'My saved task',
          createdAt: DateTime(2026, 12, 1),
          dueDate: DateTime(2026, 12, 20),
        ),
      );

      final repository = TaskRepository();
      await repository.switchUser('Alice@example.com');
      expect(repository.getAll().map((task) => task.id), ['legacy-task']);

      await repository.switchUser('bob@example.com');
      expect(repository.getAll(), isEmpty);
      await repository.mergeFromJsonList([
        Task(
          id: 'bob-task',
          title: 'Bob task',
          createdAt: DateTime(2026, 12, 2),
          dueDate: DateTime(2026, 12, 21),
        ).toJson(),
      ]);

      await repository.switchUser('alice@example.com');
      expect(repository.getAll().map((task) => task.id), ['legacy-task']);
      await repository.switchUser('bob@example.com');
      expect(repository.getAll().map((task) => task.id), ['bob-task']);
    });

    test('task sync collapses copies with the same displayed due minute',
        () async {
      final repository = TaskRepository();
      await repository.switchUser('duplicate@example.com');

      await repository.importFromJsonList([
        Task(
          id: 'client-copy',
          title: 'Repeated after sync',
          createdAt: DateTime(2026, 12, 19),
          dueDate: DateTime(2026, 12, 20, 12, 59),
        ).toJson(),
        Task(
          id: 'server-copy',
          title: 'Repeated after sync',
          createdAt: DateTime(2026, 12, 19),
          dueDate: DateTime.utc(2026, 12, 20, 12, 59),
        ).toJson(),
      ]);

      expect(repository.getAll(), hasLength(1));
      expect(repository.exportToJsonList(), hasLength(1));
    });
  });
}
