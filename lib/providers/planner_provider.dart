import 'dart:async';
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../models/planner_settings_model.dart';
import '../models/schedule_entry_model.dart';
import '../repositories/planner_repository.dart';
import '../repositories/task_repository.dart';
import '../services/notification_service.dart';
import '../services/statistics_service.dart';
import '../ai/ai_service.dart';
import '../api/api_client.dart';
import '../core/constants/hive_keys.dart';
import '../services/storage_service.dart';

// Type aliases for 100% backward compatibility with all screens
typedef PlannerSettings = PlannerSettingsModel;
typedef ScheduleEntry = ScheduleEntryModel;

class PlannerProvider extends ChangeNotifier {
  final PlannerRepository _repository = PlannerRepository();
  final StatisticsService _statsService = StatisticsService();
  final AIService _aiService = AIService();
  final StorageService _storage = StorageService();

  PlannerSettingsModel? _settings;
  List<ScheduleEntryModel> _schedule = [];
  List<ScheduleEntryModel> _postponedSchedule = [];
  List<String> _aiInsights = [];
  bool _isGenerating = false;

  // Focus Mode variables
  ScheduleEntryModel? _activeFocusEntry;
  Timer? _focusTimer;
  int _focusRemainingSeconds = 0;
  bool _isFocusPaused = false;
  int _focusTotalSeconds = 0;

  // Onboarding Status
  bool get isOnboarded => _repository.isOnboarded;

  PlannerSettingsModel get settings {
    _settings ??= PlannerSettingsModel.defaults;
    return _settings!;
  }

  List<ScheduleEntryModel> get schedule => _schedule;
  List<ScheduleEntryModel> scheduleForDate(DateTime date) =>
      _schedule.where((e) => DateUtils.isSameDay(e.startTime, date)).toList();
  List<ScheduleEntryModel> get postponedSchedule => _postponedSchedule;
  List<String> get aiInsights => _aiInsights;
  bool get isGenerating => _isGenerating;

  // ── Smart Dashboard Getters ───────────────────────────────────────────

  /// The schedule entry currently in progress (start <= now <= end).
  ScheduleEntryModel? get currentTask {
    final now = DateTime.now();
    try {
      return _schedule.firstWhere(
        (e) => !e.isCompleted && e.startTime.isBefore(now) && e.endTime.isAfter(now),
      );
    } catch (_) {
      return null;
    }
  }

  /// The next upcoming non-completed schedule entry.
  ScheduleEntryModel? get nextTask {
    final now = DateTime.now();
    try {
      return _schedule.firstWhere(
        (e) => !e.isCompleted && e.startTime.isAfter(now),
      );
    } catch (_) {
      return null;
    }
  }

  /// Total free minutes remaining in the day (before sleep).
  int get freeMinutesRemaining {
    final now = DateTime.now();
    final sleepEntry = _schedule.firstWhereOrNull((e) => e.type == 'sleep');
    final endOfDay = sleepEntry?.startTime ??
        DateTime(now.year, now.month, now.day, 22, 30);
    if (endOfDay.isBefore(now)) return 0;

    final totalRemaining = endOfDay.difference(now).inMinutes;
    final scheduledRemaining = _schedule
        .where((e) => !e.isCompleted && e.startTime.isAfter(now) && e.type != 'sleep')
        .fold<int>(0, (sum, e) => sum + e.durationMinutes);

    return (totalRemaining - scheduledRemaining).clamp(0, 1440);
  }

  /// List of next 3 upcoming reminder entries.
  List<ScheduleEntryModel> get upcomingReminders {
    final now = DateTime.now();
    return _schedule
        .where((e) =>
            !e.isCompleted &&
            e.startTime.isAfter(now) &&
            (e.type == 'reminder' || e.type == 'meal'))
        .take(3)
        .toList();
  }

  /// Today's overall completion percentage (0..100).
  int get completionPercentage {
    final tasks = _schedule.where((e) => e.type == 'task').toList();
    if (tasks.isEmpty) return 0;
    final completed = tasks.where((e) => e.isCompleted).length;
    return ((completed / tasks.length) * 100).round();
  }

  // Focus Mode Getters
  ScheduleEntryModel? get activeFocusEntry => _activeFocusEntry;
  int get focusRemainingSeconds => _focusRemainingSeconds;
  bool get isFocusPaused => _isFocusPaused;
  double get focusProgress {
    if (_focusTotalSeconds == 0) return 0.0;
    return 1.0 - (_focusRemainingSeconds / _focusTotalSeconds);
  }

  PlannerProvider() {
    _init();
  }

  Future<void> _init() async {
    _settings = await _repository.loadSettings();
    _schedule = await _repository.loadSchedule();
    _aiInsights = _statsService.getDynamicInsights(_schedule, settings);
    notifyListeners();
    // Non-blocking background sync of insights
    _syncInsightsFromBackend();
  }

  Future<void> saveOnboarding(PlannerSettingsModel settings) async {
    _settings = settings;
    await _repository.saveSettings(settings);
    notifyListeners();
  }

  Future<void> resetPlanner() async {
    _settings = null;
    _schedule = [];
    _postponedSchedule = [];
    _activeFocusEntry = null;
    _aiInsights = [];
    _focusTimer?.cancel();
    _focusTimer = null;
    await _repository.resetAll();
    notifyListeners();
  }

  Future<void> _saveSchedule() async {
    await _repository.saveSchedule(_schedule);
  }

  // ----------------------------------------------------
  // SMART SCHEDULING ENGINE (delegates to AIService with backend sync)
  // ----------------------------------------------------
  Future<void> generateSchedule(List<Task> allTasks) async {
    _isGenerating = true;
    notifyListeners();

    // Try backend scheduling first
    try {
      // 1. Sync local tasks first to make sure they are on Django
      await TaskRepository().syncWithBackend();

      // 2. Save settings to backend
      if (_settings != null) {
        await _repository.saveSettings(_settings!);
      }

      // 3. Request backend generator
      final response = await ApiClient().generateSchedule(settings.toJson());
      if (response.containsKey('data')) {
        final List listData = response['data'] is List ? response['data'] : [];
        _schedule = listData.map((e) => ScheduleEntryModel.fromJson(Map<String, dynamic>.from(e))).toList();
        _postponedSchedule = [];

        await _saveSchedule();
        _setupSmartReminders();
        await _syncInsightsFromBackend();
        _isGenerating = false;
        notifyListeners();
        return;
      }
    } catch (e) {
      debugPrint("[PlannerProvider] Backend schedule generation failed: $e. Falling back to local AI engine.");
    }

    // Offline / Error fallback
    final result = _aiService.generateSchedule(
      settings: settings,
      allTasks: allTasks,
      currentSchedule: _schedule,
    );

    _schedule = result.schedule;
    _postponedSchedule = result.postponed;

    _setupSmartReminders();
    await _saveSchedule();
    _aiInsights = _statsService.getDynamicInsights(_schedule, settings);
    _isGenerating = false;
    notifyListeners();
  }

  Future<void> regenerateSchedule({String? date}) async {
    _isGenerating = true;
    notifyListeners();
    try {
      final response = await ApiClient().regenerateSchedule(date: date);
      if (response.containsKey('data')) {
        final List listData = response['data'] is List ? response['data'] : [];
        _schedule = listData.map((e) => ScheduleEntryModel.fromJson(Map<String, dynamic>.from(e))).toList();
        await _saveSchedule();
        _setupSmartReminders();
        await _syncInsightsFromBackend();
      }
    } catch (e) {
      debugPrint("[PlannerProvider] Regenerate failed: $e");
    }
    _isGenerating = false;
    notifyListeners();
  }

  Future<void> generateScheduleForDate(DateTime date, List<Task> allTasks) async {
    _isGenerating = true;
    notifyListeners();

    final dateStr =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    List<ScheduleEntryModel>? dayEntries;
    try {
      await TaskRepository().syncWithBackend();
      final response = await ApiClient().regenerateSchedule(date: dateStr);
      if (response.containsKey('data')) {
        final List listData = response['data'] is List ? response['data'] : [];
        dayEntries = listData
            .map((e) => ScheduleEntryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('[PlannerProvider] Backend schedule for $dateStr failed: $e. Falling back to local AI engine.');
    }

    dayEntries ??= _aiService
        .generateSchedule(
          settings: settings,
          allTasks: allTasks,
          currentSchedule: scheduleForDate(date),
          targetDate: date,
        )
        .schedule;

    // Preserve entries from other dates while replacing entries for [date]
    final remaining =
        _schedule.where((e) => !DateUtils.isSameDay(e.startTime, date)).toList();
    _schedule = [...remaining, ...dayEntries]
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    await _saveSchedule();
    if (DateUtils.isSameDay(date, DateTime.now())) {
      _setupSmartReminders();
    }
    _isGenerating = false;
    notifyListeners();
  }

  Future<void> _syncInsightsFromBackend() async {
    try {
      final data = await ApiClient().getAIInsights();
      final rawInsights = data['insights'];
      if (rawInsights is List && rawInsights.isNotEmpty) {
        _aiInsights = List<String>.from(rawInsights);
        notifyListeners();
      } else {
        _aiInsights = _statsService.getDynamicInsights(_schedule, settings);
        notifyListeners();
      }
    } catch (_) {
      _aiInsights = _statsService.getDynamicInsights(_schedule, settings);
      notifyListeners();
    }
  }

  void _setupSmartReminders() async {
    final s = settings;

    try {
      await NotificationService().cancelPlannerNotifications();

      if (!_storage.readOrDefault<bool>(HiveKeys.aiSmartNotifications, true) ||
          !NotificationService().notificationsEnabled) {
        return;
      }

      int notificationId = 100;
      final now = DateTime.now();

      for (var entry in _schedule) {
        if (entry.isCompleted) continue;
        if (entry.startTime.isBefore(now)) continue;

        if (entry.type == 'reminder' && entry.title.contains('Water') && s.remindWater) {
          const msg = 'Time to drink some water. Stay hydrated!';
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Hydration Reminder 💧',
            msg,
            entry.startTime,
          );
        } else if (entry.type == 'reminder' && entry.title.contains('Stretch') && s.remindStretching) {
          const msg = 'Take 2 minutes to stretch your back and neck.';
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Stretch Break 🧘',
            msg,
            entry.startTime,
          );
        } else if (entry.type == 'task' && s.remindExercise && entry.category == 'Fitness') {
          const msg = "Don't forget your workout. Let's get moving!";
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Exercise Time 💪',
            msg,
            entry.startTime,
          );
        } else if (entry.type == 'sleep' && s.remindSleep) {
          const msg = 'Time to sleep. Good night! Rest well.';
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Wind Down for Sleep 🌙',
            msg,
            entry.startTime.subtract(const Duration(minutes: 15)),
          );
        } else if (entry.type == 'task' && entry.taskId != null) {
          final msg = "Your task '${entry.title}' starts now.";
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Task Reminder 📋',
            msg,
            entry.startTime,
          );
        } else if (entry.type == 'wake_up') {
          const msg = 'Good morning! Time to wake up.';
          await NotificationService().scheduleNotificationWithVoice(
            notificationId++,
            'Wake Up! ☀️',
            msg,
            entry.startTime,
          );
        }
      }
    } catch (e) {
      debugPrint("Failed to setup notifications: $e");
    }
  }

  void refreshNotifications() => _setupSmartReminders();

  // ----------------------------------------------------
  // LIVE AI OPTIMIZATION / RE-SCHEDULING
  // ----------------------------------------------------
  void optimizeScheduleOnTaskFinishedEarly(String entryId, DateTime finishTime) {
    final entryIndex = _schedule.indexWhere((e) => e.id == entryId);
    if (entryIndex == -1) return;

    final oldEntry = _schedule[entryIndex];
    _schedule[entryIndex] = oldEntry.copyWith(
      isCompleted: true,
      endTime: finishTime,
    );

    DateTime newStart = finishTime;
    for (int i = entryIndex + 1; i < _schedule.length; i++) {
      final nextEntry = _schedule[i];
      if (nextEntry.isCompleted) continue;

      final duration = nextEntry.endTime.difference(nextEntry.startTime);
      _schedule[i] = nextEntry.copyWith(
        startTime: newStart,
        endTime: newStart.add(duration),
      );
      newStart = _schedule[i].endTime;
    }

    _saveSchedule();
    _setupSmartReminders();
    notifyListeners();
  }

  void optimizeScheduleOnTaskDelayed(String entryId, int delayMinutes) {
    final entryIndex = _schedule.indexWhere((e) => e.id == entryId);
    if (entryIndex == -1) return;

    final oldEntry = _schedule[entryIndex];
    final updatedEndTime = oldEntry.endTime.add(Duration(minutes: delayMinutes));
    _schedule[entryIndex] = oldEntry.copyWith(endTime: updatedEndTime);

    DateTime newStart = updatedEndTime;
    for (int i = entryIndex + 1; i < _schedule.length; i++) {
      final nextEntry = _schedule[i];
      if (nextEntry.isCompleted) continue;

      final duration = nextEntry.endTime.difference(nextEntry.startTime);
      _schedule[i] = nextEntry.copyWith(
        startTime: newStart,
        endTime: newStart.add(duration),
      );
      newStart = _schedule[i].endTime;
    }

    final sleepBlock = _schedule.firstWhere(
      (e) => e.type == 'sleep',
      orElse: () => _schedule.last,
    );
    final limit = sleepBlock.startTime;

    List<ScheduleEntryModel> adjustedList = [];
    for (var item in _schedule) {
      if (item.type != 'sleep' && !item.isCompleted && item.endTime.isAfter(limit)) {
        _postponedSchedule.add(item);
      } else {
        adjustedList.add(item);
      }
    }

    if (!adjustedList.contains(sleepBlock) && _schedule.contains(sleepBlock)) {
      adjustedList.add(sleepBlock);
    }

    _schedule = adjustedList;
    _saveSchedule();
    _setupSmartReminders();
    notifyListeners();
  }

  void optimizeScheduleOnMeetingCancelled(String entryId) {
    final entryIndex = _schedule.indexWhere((e) => e.id == entryId);
    if (entryIndex == -1) return;

    final entry = _schedule[entryIndex];
    DateTime newStart = entry.startTime;

    _schedule.removeAt(entryIndex);

    for (int i = entryIndex; i < _schedule.length; i++) {
      final nextEntry = _schedule[i];
      if (nextEntry.isCompleted) continue;

      final duration = nextEntry.endTime.difference(nextEntry.startTime);
      _schedule[i] = nextEntry.copyWith(
        startTime: newStart,
        endTime: newStart.add(duration),
      );
      newStart = _schedule[i].endTime;
    }

    _saveSchedule();
    _setupSmartReminders();
    notifyListeners();
  }

  void optimizeScheduleOnNewTaskAdded(ScheduleEntryModel newEntry) {
    int insertIndex = _schedule.indexWhere((e) => !e.isCompleted && (e.type == 'task' || e.type == 'break'));
    if (insertIndex == -1) {
      insertIndex = _schedule.indexWhere((e) => e.type == 'sleep');
    }

    if (insertIndex != -1) {
      final prevEnd = insertIndex > 0 ? _schedule[insertIndex - 1].endTime : DateTime.now();

      final duration = newEntry.endTime.difference(newEntry.startTime);
      final updatedEntry = newEntry.copyWith(
        startTime: prevEnd,
        endTime: prevEnd.add(duration),
      );

      _schedule.insert(insertIndex, updatedEntry);

      DateTime pointer = updatedEntry.endTime;
      for (int i = insertIndex + 1; i < _schedule.length; i++) {
        final item = _schedule[i];
        if (item.isCompleted) continue;

        final itemDur = item.endTime.difference(item.startTime);
        _schedule[i] = item.copyWith(
          startTime: pointer,
          endTime: pointer.add(itemDur),
        );
        pointer = _schedule[i].endTime;
      }
    } else {
      _schedule.add(newEntry);
    }

    final sleepBlock = _schedule.firstWhere(
      (e) => e.type == 'sleep',
      orElse: () => ScheduleEntryModel(
        id: 'sleep',
        title: 'Sleep',
        startTime: DateTime.now(),
        endTime: DateTime.now(),
        category: 'Health',
        type: 'sleep',
      ),
    );
    final limit = sleepBlock.startTime;

    List<ScheduleEntryModel> adjustedList = [];
    for (var item in _schedule) {
      if (item.type != 'sleep' && !item.isCompleted && item.endTime.isAfter(limit)) {
        _postponedSchedule.add(item);
      } else {
        adjustedList.add(item);
      }
    }
    _schedule = adjustedList;

    _saveSchedule();
    _setupSmartReminders();
    notifyListeners();
  }

  void completeScheduleEntry(String entryId) {
    final index = _schedule.indexWhere((e) => e.id == entryId);
    if (index != -1) {
      _schedule[index] = _schedule[index].copyWith(isCompleted: true);
      _saveSchedule();

      // Update entry on Django backend
      _repository.updateScheduleEntry(_schedule[index]);

      // Update productivity score on backend
      final completed = _schedule.where((e) => e.isCompleted && e.type == 'task').length;
      final score = completionPercentage;
      ApiClient().updateInsightScore(score, completed).catchError((_) {});

      notifyListeners();
    }
  }

  // ----------------------------------------------------
  // FOCUS MODE
  // ----------------------------------------------------
  void startFocusSession(ScheduleEntryModel entry) {
    _activeFocusEntry = entry;
    _isFocusPaused = false;
    _focusTotalSeconds = entry.endTime.difference(entry.startTime).inSeconds;
    _focusRemainingSeconds = _focusTotalSeconds;

    _focusTimer?.cancel();
    _focusTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isFocusPaused) {
        if (_focusRemainingSeconds > 0) {
          _focusRemainingSeconds--;
          notifyListeners();
        } else {
          stopFocusSession(completed: true);
        }
      }
    });

    notifyListeners();
  }

  void pauseFocusSession() {
    _isFocusPaused = true;
    notifyListeners();
  }

  void resumeFocusSession() {
    _isFocusPaused = false;
    notifyListeners();
  }

  void stopFocusSession({bool completed = false}) {
    _focusTimer?.cancel();
    _focusTimer = null;

    if (completed && _activeFocusEntry != null) {
      completeScheduleEntry(_activeFocusEntry!.id);
      _statsService.recordCompletedTask(_activeFocusEntry!);
    }

    _activeFocusEntry = null;
    _focusRemainingSeconds = 0;
    _isFocusPaused = false;
    notifyListeners();
  }

  // ----------------------------------------------------
  // DAILY INSIGHTS & HISTORICAL DATA
  // ----------------------------------------------------
  void incrementWaterIntake() async {
    await _statsService.incrementWaterIntake();
    notifyListeners();
  }

  Map<String, dynamic> getTodayStats() {
    return _statsService.getTodayStats(_schedule);
  }

  void recordTaskCompletion(String category, String title, int durationMinutes) async {
    await _statsService.recordTaskCompletionPattern(category, title, durationMinutes);
  }

  List<String> getHabitInsights() {
    return _statsService.getHabitInsights();
  }

  String getLearnedPeakTime() {
    return _statsService.getLearnedPeakTime(settings);
  }

  Map<String, List<double>> getWeeklyChartData() {
    return _statsService.getWeeklyChartData();
  }
}

// Extension to safely search without try/catch
extension _IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
