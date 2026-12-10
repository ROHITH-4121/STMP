import 'package:hive_flutter/hive_flutter.dart';
import '../models/task_model.dart';
import '../core/constants/hive_keys.dart';
import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/logger.dart';
import '../services/storage_service.dart';
import '../api/api_client.dart';

/// Repository responsible for all [Task] persistence and synchronization.
class TaskRepository {
  static final TaskRepository _instance = TaskRepository._internal();
  factory TaskRepository() => _instance;
  TaskRepository._internal();

  static const String _tag = 'TaskRepository';
  final StorageService _storage = StorageService();
  final ApiClient _apiClient = ApiClient();

  Box<Task>? _userTaskBox;
  String? _currentEmail;

  Box<Task> get _box => _userTaskBox ?? Hive.box<Task>(HiveKeys.tasksBox);

  // ── Initialization ────────────────────────────────────────────────────

  /// Switch to the per-user task box for [email].
  Future<void> switchUser(String? email) async {
    if (_currentEmail == email) return;
    _currentEmail = email;

    if (email != null && email.isNotEmpty) {
      final boxName = HiveKeys.userTaskBox(email);
      _userTaskBox = await _storage.openBox<Task>(boxName);
      AppLogger.info('Switched task box to: $boxName', tag: _tag);
    } else {
      _userTaskBox = null;
    }
  }

  // ── Queries ───────────────────────────────────────────────────────────

  List<Task> getAll() => _box.values.toList();

  List<Task> getPending() => _box.values.where((t) => !t.isCompleted).toList();

  List<Task> getCompleted() => _box.values.where((t) => t.isCompleted).toList();

  List<Task> getFiltered({String query = '', String priority = 'All'}) {
    var list = getAll();

    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      list = list
          .where((t) =>
              t.title.toLowerCase().contains(q) ||
              t.category.toLowerCase().contains(q))
          .toList();
    }
    if (priority != 'All') {
      list = list.where((t) => t.priority == priority).toList();
    }

    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      final pA = AppConstants.priorities.indexOf(a.priority);
      final pB = AppConstants.priorities.indexOf(b.priority);
      if (pA != pB) return pA.compareTo(pB);
      return a.dueDate.compareTo(b.dueDate);
    });

    return list;
  }

  bool isDuplicate(String title) => _box.values.any(
        (t) => t.title.toLowerCase().trim() == title.toLowerCase().trim(),
      );

  // ── Commands ──────────────────────────────────────────────────────────

  Future<void> save(Task task) async {
    try {
      await _box.put(task.id, task);
      AppLogger.debug('Saved task locally: ${task.id}', tag: _tag);
      
      // Perform background sync to push update to backend
      _triggerBackgroundSync();
    } catch (e, st) {
      AppLogger.error('Failed to save task ${task.id}', exception: e, stackTrace: st, tag: _tag);
      throw TaskException('Failed to save task "${task.title}"', cause: e);
    }
  }

  Future<void> delete(String taskId) async {
    try {
      await _box.delete(taskId);
      AppLogger.debug('Deleted task locally: $taskId', tag: _tag);

      // Perform background sync of delete operation
      _triggerBackgroundDelete(taskId);
    } catch (e, st) {
      AppLogger.error('Failed to delete task $taskId', exception: e, stackTrace: st, tag: _tag);
      throw TaskException('Failed to delete task', cause: e);
    }
  }

  Future<void> toggleCompleted(Task task) async {
    task.isCompleted = !task.isCompleted;
    await save(task);
  }

  Future<void> clearAll() async {
    try {
      final ids = _box.keys.map((k) => k.toString()).toList();
      await _box.clear();
      AppLogger.info('Cleared all tasks locally', tag: _tag);

      // Sync clear operation with backend
      if (ids.isNotEmpty) {
        _triggerBackgroundClear(ids);
      }
    } catch (e) {
      throw TaskException('Failed to clear tasks', cause: e);
    }
  }

  // ── Synchronization ───────────────────────────────────────────────────

  /// Bidirectional sync: uploads local tasks and pulls the master list from Django.
  Future<void> syncWithBackend() async {
    try {
      final localTasks = exportToJsonList();
      AppLogger.info('Syncing ${localTasks.length} tasks with Django backend...', tag: _tag);
      final remoteTasks = await _apiClient.bulkSyncTasks(localTasks);
      // Treat the response as updates. A temporarily empty or partial backend
      // response must never erase the device's only copy of locally saved tasks.
      await mergeFromJsonList(remoteTasks);
      AppLogger.info('Successfully synced tasks. Master list has ${remoteTasks.length} tasks.', tag: _tag);
    } catch (e) {
      AppLogger.warning('Failed to sync tasks with backend: $e. Using offline data.', tag: _tag);
    }
  }

  void _triggerBackgroundSync() {
    syncWithBackend().catchError((e) {
      AppLogger.warning('Background tasks sync failed: $e', tag: _tag);
    });
  }

  void _triggerBackgroundDelete(String id) {
    _apiClient.deleteTask(id).catchError((e) {
      AppLogger.warning('Background single task delete failed: $e. Retrying via bulk sync.', tag: _tag);
      syncWithBackend();
    });
  }

  void _triggerBackgroundClear(List<String> ids) {
    _apiClient.bulkDeleteTasks(ids).catchError((e) {
      AppLogger.warning('Background clear tasks failed: $e', tag: _tag);
    });
  }

  // ── Export / Import (for BackupService) ───────────────────────────────

  List<Map<String, dynamic>> exportToJsonList() =>
      _box.values.map((t) => t.toJson()).toList();

  Future<void> mergeFromJsonList(List<dynamic> list) async {
    for (final item in list) {
      if (item is! Map) continue;
      final task = Task.fromJson(Map<String, dynamic>.from(item));
      if (task.id.isNotEmpty) await _box.put(task.id, task);
    }
  }

  Future<void> importFromJsonList(List<dynamic> list) async {
    await _box.clear();
    for (final item in list) {
      final task = Task.fromJson(Map<String, dynamic>.from(item));
      if (task.id.isNotEmpty) await _box.put(task.id, task);
    }
    AppLogger.info('Imported ${list.length} tasks', tag: _tag);
  }

  // ── Sample tasks (first-ever use) ─────────────────────────────────────

  Future<void> maybeAddSampleTasks(String? email) async {
    final sampleKey = HiveKeys.sampleTasksAdded(email ?? 'default');
    final alreadyAdded = _storage.readOrDefault<bool>(sampleKey, false);
    if (alreadyAdded || _box.isNotEmpty) {
      await _storage.write(sampleKey, true);
      return;
    }

    final now = DateTime.now();
    final samples = [
      Task(
        id: AppConstants.sampleTask1Id,
        title: 'AI Project Submission',
        priority: AppConstants.priorityHigh,
        dueDate: now.add(const Duration(days: 2, hours: 3)),
        category: AppConstants.categoryStudy,
        createdAt: now,
        notes: 'Complete the final report and submit.',
        hasReminder: true,
        reminderType: AppConstants.reminderOneTime,
      ),
      Task(
        id: AppConstants.sampleTask2Id,
        title: 'Machine Learning Exam',
        priority: AppConstants.priorityHigh,
        dueDate: now.add(const Duration(days: 3, hours: 4)),
        category: AppConstants.categoryStudy,
        createdAt: now,
      ),
      Task(
        id: AppConstants.sampleTask3Id,
        title: 'Morning Workout',
        priority: AppConstants.priorityMedium,
        dueDate: now.add(const Duration(days: 1, hours: 7)),
        category: AppConstants.categoryPersonal,
        createdAt: now,
        reminderType: AppConstants.reminderDaily,
        hasReminder: true,
      ),
    ];

    for (final task in samples) {
      await _box.put(task.id, task);
    }
    await _storage.write(sampleKey, true);
    AppLogger.info('Sample tasks added for ${email ?? "default"}', tag: _tag);
  }
}
