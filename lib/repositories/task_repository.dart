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
  int _switchGeneration = 0;

  Box<Task> get _box => _userTaskBox ?? Hive.box<Task>(HiveKeys.tasksBox);

  // ── Initialization ────────────────────────────────────────────────────

  /// Switch to the per-user task box for [email].
  Future<void> switchUser(String? email) async {
    final trimmedEmail = email?.toLowerCase().trim();
    final normalizedEmail =
        trimmedEmail == null || trimmedEmail.isEmpty ? null : trimmedEmail;
    if (_currentEmail == normalizedEmail &&
        (normalizedEmail == null || _userTaskBox != null)) {
      return;
    }
    final generation = ++_switchGeneration;
    _currentEmail = normalizedEmail;

    if (normalizedEmail != null && normalizedEmail.isNotEmpty) {
      final boxName = HiveKeys.userTaskBox(normalizedEmail);
      final accountBox = await _storage.openBox<Task>(boxName);
      if (generation != _switchGeneration) return;
      _userTaskBox = accountBox;
      await _migrateLegacyTasksOnce(accountBox);
      if (generation != _switchGeneration) return;
      AppLogger.info('Switched task box to: $boxName', tag: _tag);
    } else {
      _userTaskBox = null;
    }
  }

  /// Moves pre per-account tasks to one account once, then leaves the legacy
  /// box out of all other accounts so their data stays private.
  Future<void> _migrateLegacyTasksOnce(Box<Task> accountBox) async {
    final settings = Hive.box(HiveKeys.settingsBox);
    if (settings.get(HiveKeys.legacyTasksMigrated, defaultValue: false) ==
        true) {
      return;
    }
    final legacyBox = await _storage.openBox<Task>(HiveKeys.tasksBox);
    if (accountBox.isEmpty && legacyBox.isNotEmpty) {
      for (final task in legacyBox.values.toList()) {
        // HiveObject instances can belong to only one box; copy the model
        // before placing the legacy record in the account-specific box.
        await accountBox.put(task.id, task.copyWith());
      }
      AppLogger.info(
        'Migrated ${legacyBox.length} legacy tasks into the first account task box.',
        tag: _tag,
      );
    }
    await settings.put(HiveKeys.legacyTasksMigrated, true);
  }

  bool _isCurrentBox(Box<Task> box, String? email) =>
      _currentEmail == email && identical(_box, box);

  // ── Queries ───────────────────────────────────────────────────────────

  List<Task> getAll() {
    // Older sync responses could insert the same task under multiple IDs.
    // Collapse exact title + due-minute duplicates for display and planning;
    // tasks with the same title at different times remain separate.
    final unique = <String, Task>{};
    for (final task in _box.values) {
      final key = _duplicateKey(task);
      final existing = unique[key];
      if (existing == null || (task.isCompleted && !existing.isCompleted)) {
        unique[key] = task;
      }
    }
    return unique.values.toList();
  }

  List<Task> getPending() => getAll().where((t) => !t.isCompleted).toList();

  List<Task> getCompleted() => getAll().where((t) => t.isCompleted).toList();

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
      AppLogger.error('Failed to save task ${task.id}',
          exception: e, stackTrace: st, tag: _tag);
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
      AppLogger.error('Failed to delete task $taskId',
          exception: e, stackTrace: st, tag: _tag);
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
    final email = _currentEmail;
    final box = _box;
    await _compactDuplicates(box);
    if (!_isCurrentBox(box, email)) return;
    final localTasks = getAll().map((task) => task.toJson()).toList();
    AppLogger.info('Syncing ${localTasks.length} tasks with Django backend...',
        tag: _tag);

    // Push local edits first. An empty local box must not be sent as a bulk
    // write because the account may have data saved on another device.
    if (localTasks.isNotEmpty) {
      try {
        final acknowledged = await _apiClient.bulkSyncTasks(localTasks);
        if (!_isCurrentBox(box, email)) return;
        await mergeFromJsonList(acknowledged, targetBox: box);
      } catch (e) {
        AppLogger.warning('Could not upload local tasks before pull: $e',
            tag: _tag);
      }
    }

    if (!_isCurrentBox(box, email)) return;

    // Always pull after the push, including on a fresh install where the
    // account-specific local box starts empty.
    try {
      final remoteTasks = await _apiClient.getTasks();
      if (!_isCurrentBox(box, email)) return;
      await mergeFromJsonList(remoteTasks, targetBox: box);
      AppLogger.info('Synced ${box.length} account tasks with Django.',
          tag: _tag);
    } catch (e) {
      AppLogger.warning(
          'Failed to sync tasks with backend: $e. Using offline data.',
          tag: _tag);
    }
  }

  void _triggerBackgroundSync() {
    syncWithBackend().catchError((e) {
      AppLogger.warning('Background tasks sync failed: $e', tag: _tag);
    });
  }

  void _triggerBackgroundDelete(String id) {
    _apiClient.deleteTask(id).catchError((e) {
      AppLogger.warning(
          'Background single task delete failed: $e. Retrying via bulk sync.',
          tag: _tag);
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
      getAll().map((task) => task.toJson()).toList();

  Future<void> mergeFromJsonList(
    List<dynamic> list, {
    Box<Task>? targetBox,
  }) async {
    final destination = targetBox ?? _box;
    for (final item in list) {
      if (item is! Map) continue;
      final task = Task.fromJson(Map<String, dynamic>.from(item));
      if (task.id.isEmpty) continue;

      Task? duplicate;
      for (final existing in destination.values) {
        if (_duplicateKey(existing) == _duplicateKey(task)) {
          duplicate = existing;
          break;
        }
      }

      if (duplicate == null || duplicate.id == task.id) {
        await destination.put(task.id, task);
      } else if (task.isCompleted && !duplicate.isCompleted) {
        await destination.put(duplicate.id, task.copyWith(id: duplicate.id));
      }
    }
  }

  Future<void> importFromJsonList(List<dynamic> list) async {
    await _box.clear();
    await mergeFromJsonList(list, targetBox: _box);
    AppLogger.info('Imported ${list.length} tasks', tag: _tag);
  }

  String _duplicateKey(Task task) {
    final title =
        task.title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final due = task.dueDate;
    final dueMinute = "${due.year.toString().padLeft(4, '0')}-"
        "${due.month.toString().padLeft(2, '0')}-"
        "${due.day.toString().padLeft(2, '0')}T"
        "${due.hour.toString().padLeft(2, '0')}:"
        "${due.minute.toString().padLeft(2, '0')}";
    // Compare the wall-clock value shown by the app. Django may return a
    // timezone-aware value while the local Hive copy is timezone-naive.
    return '$title|$dueMinute';
  }

  Future<void> _compactDuplicates(Box<Task> box) async {
    final unique = <String, Task>{};
    final duplicateIds = <dynamic>[];
    for (final task in box.values) {
      final key = _duplicateKey(task);
      final existing = unique[key];
      if (existing == null) {
        unique[key] = task;
      } else if (task.isCompleted && !existing.isCompleted) {
        duplicateIds.add(existing.id);
        unique[key] = task;
      } else {
        duplicateIds.add(task.id);
      }
    }
    if (duplicateIds.isNotEmpty) {
      await box.deleteAll(duplicateIds);
    }
  }

  /// Remove demo tasks that older versions seeded into every account.
  /// IDs are scoped by the backend to the authenticated user.
  Future<void> removeSampleTasks() async {
    const sampleIds = ['sample_1', 'sample_2', 'sample_3'];
    final localIds = sampleIds.where(_box.containsKey).toList();
    if (localIds.isNotEmpty) {
      await _box.deleteAll(localIds);
    }
    try {
      await _apiClient.bulkDeleteTasks(sampleIds);
    } catch (e) {
      AppLogger.warning('Could not remove legacy demo tasks from backend: $e',
          tag: _tag);
    }
  }
}
