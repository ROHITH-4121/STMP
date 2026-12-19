import 'dart:async';

import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../repositories/task_repository.dart';
import '../services/notification_service.dart';

/// Task State Management Provider.
///
/// Keeps UI reactive while delegating persistence and filtering logic to [TaskRepository].
class TaskProvider extends ChangeNotifier with WidgetsBindingObserver {
  final TaskRepository _repository = TaskRepository();
  String? _currentUserEmail;
  bool _hasInitializedUser = false;
  int _userGeneration = 0;
  bool _isLoadingUserData = false;
  bool _syncInProgress = false;
  bool _syncAgain = false;

  TaskProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _currentUserEmail != null &&
        !_isLoadingUserData) {
      unawaited(syncTasks());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> updateUser(String? email) async {
    final normalizedEmail = email?.toLowerCase().trim();
    if (_hasInitializedUser && _currentUserEmail == normalizedEmail) return;

    final generation = ++_userGeneration;
    final previousTasks = tasks;
    _currentUserEmail = normalizedEmail;
    _isLoadingUserData = true;
    notifyListeners();
    await _repository.switchUser(normalizedEmail);
    if (generation != _userGeneration) return;

    _hasInitializedUser = true;
    _isLoadingUserData = false;
    // Show this account's local cache immediately. Network requests below must
    // never hold the Home screen on an empty/loading state.
    notifyListeners();

    for (final task in previousTasks) {
      await NotificationService().cancelTaskReminders(task.id);
    }
    unawaited(syncTaskReminders());

    if (normalizedEmail != null && normalizedEmail.isNotEmpty) {
      unawaited(_syncAccountData(normalizedEmail, generation));
    }
  }

  Future<void> _syncAccountData(String email, int generation) async {
    await _repository.removeSampleTasks();
    if (generation != _userGeneration || _currentUserEmail != email) return;
    await syncTasks();
    if (generation != _userGeneration || _currentUserEmail != email) return;
    notifyListeners();
  }

  // ── Getters ───────────────────────────────────────────────────────────
  bool get isLoadingUserData => _isLoadingUserData;
  List<Task> get tasks => _isLoadingUserData ? [] : _repository.getAll();
  List<Task> get pendingTasks =>
      _isLoadingUserData ? [] : _repository.getPending();
  List<Task> get completedTasks =>
      _isLoadingUserData ? [] : _repository.getCompleted();

  // ── CRUD operations ───────────────────────────────────────────────────
  Future<bool> addTask(Task task) async {
    if (_repository.isDuplicate(task.title)) {
      debugPrint('[TaskProvider] Duplicate task prevented: ${task.title}');
      return true;
    }
    await _repository.save(task);
    if (task.hasReminder && NotificationService().notificationsEnabled) {
      await NotificationService().ensureReminderPermissions();
    }
    final remindersScheduled =
        await NotificationService().syncTaskReminder(task);
    NotificationService().showInstantNotification(
      'Task Added ✓',
      'Your task "${task.title}" has been created successfully.',
    );
    notifyListeners();
    return remindersScheduled || !task.hasReminder;
  }

  Future<bool> updateTask(Task task) async {
    await _repository.save(task);
    if (task.hasReminder && NotificationService().notificationsEnabled) {
      await NotificationService().ensureReminderPermissions();
    }
    final remindersScheduled =
        await NotificationService().syncTaskReminder(task);
    notifyListeners();
    return remindersScheduled || !task.hasReminder;
  }

  Future<void> deleteTask(Task task) async {
    await _repository.delete(task.id);
    await NotificationService().cancelTaskReminders(task.id);
    notifyListeners();
  }

  Future<void> restoreTask(Task task) async {
    await _repository.save(task);
    await NotificationService().syncTaskReminder(task);
    notifyListeners();
  }

  Future<void> clearAllTasks() async {
    final existingTasks = tasks;
    await _repository.clearAll();
    for (final task in existingTasks) {
      await NotificationService().cancelTaskReminders(task.id);
    }
    notifyListeners();
  }

  Future<void> toggleTaskStatus(Task task) async {
    await _repository.toggleCompleted(task);
    if (task.isCompleted) {
      await NotificationService().cancelTaskReminders(task.id);
    } else {
      await NotificationService().syncTaskReminder(task);
    }
    notifyListeners();
  }

  // ── Sync with Backend ─────────────────────────────────────────────────
  Future<void> syncTasks() async {
    if (_syncInProgress) {
      _syncAgain = true;
      return;
    }
    _syncInProgress = true;
    try {
      do {
        _syncAgain = false;
        await _repository.syncWithBackend();
        await syncTaskReminders();
        notifyListeners();
      } while (_syncAgain);
    } finally {
      _syncInProgress = false;
    }
  }

  Future<void> syncTaskReminders() async {
    for (final task in tasks) {
      await NotificationService().syncTaskReminder(task);
    }
  }

  // ── Filtering & Sorting ───────────────────────────────────────────────
  List<Task> getFilteredTasks({String query = '', String filter = 'All'}) {
    if (_isLoadingUserData) return [];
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
