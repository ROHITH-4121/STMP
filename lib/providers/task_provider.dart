import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../repositories/task_repository.dart';
import '../services/notification_service.dart';

/// Task State Management Provider.
///
/// Keeps UI reactive while delegating persistence and filtering logic to [TaskRepository].
class TaskProvider extends ChangeNotifier {
  final TaskRepository _repository = TaskRepository();
  String? _currentUserEmail;

  TaskProvider();

  Future<void> updateUser(String? email) async {
    if (_currentUserEmail == email) return;
    _currentUserEmail = email;
    await _repository.switchUser(email);
    if (email != null && email.isNotEmpty) {
      await _repository.maybeAddSampleTasks(email);
      // Synchronize with Django backend when user is updated
      await syncTasks();
    }
    notifyListeners();
  }

  // ── Getters ───────────────────────────────────────────────────────────
  List<Task> get tasks => _repository.getAll();
  List<Task> get pendingTasks => _repository.getPending();
  List<Task> get completedTasks => _repository.getCompleted();

  // ── CRUD operations ───────────────────────────────────────────────────
  Future<void> addTask(Task task) async {
    if (_repository.isDuplicate(task.title)) {
      debugPrint('[TaskProvider] Duplicate task prevented: ${task.title}');
      return;
    }
    await _repository.save(task);
    NotificationService().showInstantNotification(
      'Task Added ✓',
      'Your task "${task.title}" has been created successfully.',
    );
    notifyListeners();
  }

  Future<void> updateTask(Task task) async {
    await _repository.save(task);
    notifyListeners();
  }

  Future<void> deleteTask(Task task) async {
    await _repository.delete(task.id);
    notifyListeners();
  }

  Future<void> restoreTask(Task task) async {
    await _repository.save(task);
    notifyListeners();
  }

  Future<void> clearAllTasks() async {
    await _repository.clearAll();
    notifyListeners();
  }

  void toggleTaskStatus(Task task) async {
    await _repository.toggleCompleted(task);
    notifyListeners();
  }

  // ── Sync with Backend ─────────────────────────────────────────────────
  Future<void> syncTasks() async {
    await _repository.syncWithBackend();
    notifyListeners();
  }

  // ── Filtering & Sorting ───────────────────────────────────────────────
  List<Task> getFilteredTasks({String query = '', String filter = 'All'}) {
    return _repository.getFiltered(query: query, priority: filter);
  }

  // ── Export/Import helpers (for BackupService) ─────────────────────────
  List<Map<String, dynamic>> exportToMapList() {
    return _repository.exportToJsonList();
  }

  Future<void> importFromMapList(List<dynamic> mapList) async {
    await _repository.importFromJsonList(mapList);
    notifyListeners();
  }

  void refresh() {
    notifyListeners();
  }
}
