import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../models/planner_settings_model.dart';
import '../models/schedule_entry_model.dart';
import '../core/utils/date_utils.dart';
import 'task_prioritizer.dart';

/// Smart scheduling engine for generating lifestyle-aware daily time-blocked schedules.
///
/// Enhanced with:
///  - Working days enforcement
///  - Hydration reminders every 2 hours
///  - Stretching breaks every 90 min of work
///  - Goal-based session injection
///  - Real meal times from settings (not hardcoded)
///  - Sleep preparation block
///  - 7-factor AI task prioritization
class ScheduleGenerator {
  const ScheduleGenerator();

  static const _prioritizer = TaskPrioritizer();

  /// Generates a schedule list and returns a [ScheduleResult].
  ScheduleResult generateSchedule({
    required PlannerSettingsModel settings,
    required List<Task> allTasks,
    required List<ScheduleEntryModel> currentSchedule,
    DateTime? targetDate,
  }) {
    final s = settings;
    final now = targetDate ?? DateTime.now();

    final wakeTime = AppDateUtils.parseTimeOfDay(s.wakeUpTime, now);
    final parsedSleep = AppDateUtils.parseTimeOfDay(s.sleepTime, now);
    final sleepTime = parsedSleep.isBefore(wakeTime)
        ? parsedSleep.add(const Duration(days: 1))
        : parsedSleep;

    // Preserve completed entries
    final Map<String, ScheduleEntryModel> completedEntries = {};
    for (var entry in currentSchedule) {
      if (entry.isCompleted) completedEntries[entry.id] = entry;
    }

    List<ScheduleEntryModel> generated = [];
    DateTime currentTime = wakeTime;

    // Track work minutes for stretch reminders
    int consecutiveWorkMinutes = 0;
    int hydrationCheckMinutes = 0;

    void addBlock(
      String id,
      String title,
      int durationMinutes,
      String category,
      String type, {
      String priority = 'Medium',
      String difficulty = 'Low',
      String? taskId,
    }) {
      if (durationMinutes <= 0) return;
      final end = currentTime.add(Duration(minutes: durationMinutes));
      if (end.isAfter(sleepTime)) return;
      generated.add(ScheduleEntryModel(
        id: id,
        title: title,
        startTime: currentTime,
        endTime: end,
        category: category,
        type: type,
        priority: priority,
        difficulty: difficulty,
        taskId: taskId,
      ));
      currentTime = end;

      // Track consecutive work for stretch reminders
      if (type == 'work_session' || type == 'task') {
        consecutiveWorkMinutes += durationMinutes;
        hydrationCheckMinutes += durationMinutes;
      } else if (type == 'break' || type == 'meal' || type == 'reminder') {
        consecutiveWorkMinutes = 0;
      } else {
        hydrationCheckMinutes += durationMinutes;
      }
    }

    void addStretchIfNeeded() {
      if (consecutiveWorkMinutes >= 90 && s.remindStretching) {
        addBlock('stretch_${currentTime.millisecondsSinceEpoch}',
            'Stretch Break 🧘', 10, 'Health', 'reminder');
        consecutiveWorkMinutes = 0;
      }
    }

    void addWaterIfNeeded() {
      if (hydrationCheckMinutes >= 120 && s.remindWater) {
        addBlock('water_${currentTime.millisecondsSinceEpoch}',
            'Drink Water 💧', 5, 'Health', 'reminder');
        hydrationCheckMinutes = 0;
      }
    }

    // ── 1. Sleep block (placed at end of sorted list later) ──────────────
    final sleepBlock = ScheduleEntryModel(
      id: 'sleep_block',
      title: 'Sleep 💤',
      startTime: sleepTime,
      endTime: sleepTime.add(const Duration(hours: 7, minutes: 30)),
      category: 'Health',
      type: 'sleep',
      priority: 'High',
    );

    // ── 2. Wake up routine ────────────────────────────────────────────────
    addBlock('wake_up_block', 'Wake Up & Refresh ☀️', 10, 'Routine', 'wake_up');

    if (s.remindWater) {
      addBlock('water_morning', 'Drink Water 💧', 5, 'Health', 'reminder');
      hydrationCheckMinutes = 0;
    }
    if (s.remindStretching) {
      addBlock(
          'stretch_morning', 'Morning Stretch 🧘', 10, 'Health', 'reminder');
      consecutiveWorkMinutes = 0;
    }

    // ── 3. Exercise ───────────────────────────────────────────────────────
    if (s.exerciseMinutes > 0) {
      addBlock('exercise_block', 'Exercise Session 💪', s.exerciseMinutes,
          'Fitness', 'task',
          priority: 'High');
      consecutiveWorkMinutes = 0;
    }

    // ── 4. Morning prep ───────────────────────────────────────────────────
    if (s.bathMinutes > 0)
      addBlock('bath_block', 'Bath & Freshen Up 🚿', s.bathMinutes, 'Personal',
          'task');
    if (s.readyMinutes > 0)
      addBlock('ready_block', 'Getting Ready 👔', s.readyMinutes, 'Personal',
          'task');

    // ── 5. Breakfast ──────────────────────────────────────────────────────
    if (s.breakfastMinutes > 0) {
      addBlock('breakfast_block', 'Breakfast 🍳', s.breakfastMinutes, 'Health',
          'meal');
    }

    // ── 6. Meditation ─────────────────────────────────────────────────────
    if (s.meditationMinutes > 0) {
      addBlock('meditation_block', 'Meditation 🧘', s.meditationMinutes,
          'Personal', 'task');
    }

    // ── 7. Work / College block ───────────────────────────────────────────
    final isWeekend =
        now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;
    final isWorkingDay = s.workingDays.contains(now.weekday);
    final hasWorkToday = isWorkingDay || (isWeekend && s.workOnWeekends);

    final workStart = AppDateUtils.parseTimeOfDay(s.leaveTime, now);
    final workEnd = AppDateUtils.parseTimeOfDay(s.returnTime, now);
    final workCategory = s.workMode == 'College' ? 'Study' : 'Work';
    final workTitle =
        s.workMode == 'College' ? 'College Classes 📚' : 'Deep Focus Work 💼';

    List<DateTimeRange> freeSlots = [];

    if (hasWorkToday && workStart.isBefore(sleepTime)) {
      // Time before commute/work
      final freeBeforeWork = workStart.isAfter(currentTime)
          ? workStart.difference(currentTime).inMinutes
          : 0;
      if (freeBeforeWork > 30) {
        final readingSlot =
            (freeBeforeWork - (s.commuteMinutes > 0 ? s.commuteMinutes : 0))
                .clamp(0, 60);
        if (readingSlot > 10) {
          addBlock('pre_work_reading', 'Personal Development 📖', readingSlot,
              'Personal', 'task');
        }
      }

      // Commute to work
      // Work hours are a protected block. Morning routines can run long, but
      // they must never make the planner treat a work day as a free day.
      if (currentTime.isBefore(workStart)) currentTime = workStart;
      if (s.commuteMinutes > 0 && s.workMode != 'Home') {
        addBlock(
            'commute_to_work',
            'Commute to ${s.workMode == 'College' ? 'College' : 'Work'} 🚌',
            s.commuteMinutes,
            'Routine',
            'commute');
      } else {
        if (currentTime.isBefore(workStart)) currentTime = workStart;
      }

      // Morning work
      final lunchBreakPoint = workStart.add(Duration(
          hours: ((workEnd.difference(workStart).inHours / 2)).floor()));
      final morningWorkDur = lunchBreakPoint.difference(currentTime).inMinutes;
      if (morningWorkDur > 0) {
        addBlock('work_morning', '$workTitle (Morning)', morningWorkDur,
            workCategory, 'work_session',
            priority: 'High', difficulty: 'High');
      }
      addStretchIfNeeded();
      addWaterIfNeeded();

      // Lunch
      if (s.lunchMinutes > 0) {
        addBlock(
            'lunch_block', 'Lunch Break 🍱', s.lunchMinutes, 'Health', 'meal');
      }
      if (s.remindWater) {
        addBlock('water_midday', 'Drink Water 💧', 5, 'Health', 'reminder');
        hydrationCheckMinutes = 0;
      }

      // Afternoon work
      final afternoonWorkDur = workEnd.difference(currentTime).inMinutes;
      if (afternoonWorkDur > 15) {
        addBlock('work_afternoon', '$workTitle (Afternoon)', afternoonWorkDur,
            workCategory, 'work_session',
            priority: 'High', difficulty: 'Medium');
        addStretchIfNeeded();
      }

      currentTime = workEnd.isAfter(currentTime) ? workEnd : currentTime;

      // Commute home
      if (s.commuteMinutes > 0 && s.workMode != 'Home') {
        addBlock('commute_home', 'Commute Home 🏠', s.commuteMinutes, 'Routine',
            'commute');
      }
    } else {
      // No formal work today — free morning schedule
      final lunchTarget = DateTime(now.year, now.month, now.day, 13, 0);
      final freeBeforeLunch = lunchTarget.difference(currentTime).inMinutes;
      if (freeBeforeLunch > 30) {
        freeSlots.add(DateTimeRange(start: currentTime, end: lunchTarget));
      }
      if (lunchTarget.isAfter(currentTime)) currentTime = lunchTarget;
      if (s.lunchMinutes > 0) {
        addBlock(
            'lunch_block', 'Lunch Break 🍱', s.lunchMinutes, 'Health', 'meal');
      }
    }

    // ── 8. Evening free slots ─────────────────────────────────────────────
    final dinnerTime = DateTime(now.year, now.month, now.day, 19, 30);
    final effectiveDinnerTime = currentTime.isAfter(dinnerTime)
        ? currentTime.add(const Duration(minutes: 30))
        : dinnerTime;

    // Free afternoon / evening slot for tasks
    if (effectiveDinnerTime.difference(currentTime).inMinutes > 20) {
      freeSlots
          .add(DateTimeRange(start: currentTime, end: effectiveDinnerTime));
    }

    // ── 9. Schedule prioritized tasks in free slots ───────────────────────
    final pendingTasks = <String, Task>{
      for (final task in allTasks.where((task) => !task.isCompleted))
        task.id: task,
    }.values.toList();
    final sortedTasks = _prioritizer.sortByPriority(pendingTasks, settings: s);

    List<ScheduleEntryModel> scheduledTasks = [];
    List<ScheduleEntryModel> postponed = [];

    int taskIndex = 0;
    for (var slot in freeSlots) {
      DateTime slotPointer = slot.start;
      final slotEnd = slot.end;

      while (slotPointer.isBefore(slotEnd) && taskIndex < sortedTasks.length) {
        final task = sortedTasks[taskIndex];
        final int taskDuration = s.focusDuration;
        final int breakDur = s.breakDuration;
        final remainingSlotMin = slotEnd.difference(slotPointer).inMinutes;

        if (remainingSlotMin >= taskDuration) {
          scheduledTasks.add(ScheduleEntryModel(
            id: 'task_${task.id}',
            title: task.title,
            startTime: slotPointer,
            endTime: slotPointer.add(Duration(minutes: taskDuration)),
            category: task.category,
            type: 'task',
            taskId: task.id,
            priority: task.priority,
          ));
          slotPointer = slotPointer.add(Duration(minutes: taskDuration));

          // Water check
          hydrationCheckMinutes += taskDuration;
          consecutiveWorkMinutes += taskDuration;
          if (hydrationCheckMinutes >= 120 && s.remindWater) {
            scheduledTasks.add(ScheduleEntryModel(
              id: 'water_${slotPointer.millisecondsSinceEpoch}',
              title: 'Drink Water 💧',
              startTime: slotPointer,
              endTime: slotPointer.add(const Duration(minutes: 5)),
              category: 'Health',
              type: 'reminder',
            ));
            slotPointer = slotPointer.add(const Duration(minutes: 5));
            hydrationCheckMinutes = 0;
          }

          // Stretch check
          if (consecutiveWorkMinutes >= 90 && s.remindStretching) {
            scheduledTasks.add(ScheduleEntryModel(
              id: 'stretch_${slotPointer.millisecondsSinceEpoch}',
              title: 'Stretch Break 🧘',
              startTime: slotPointer,
              endTime: slotPointer.add(const Duration(minutes: 10)),
              category: 'Health',
              type: 'reminder',
            ));
            slotPointer = slotPointer.add(const Duration(minutes: 10));
            consecutiveWorkMinutes = 0;
          }

          // Short break after task
          if (breakDur > 0 &&
              slotPointer.add(Duration(minutes: breakDur)).isBefore(slotEnd)) {
            scheduledTasks.add(ScheduleEntryModel(
              id: 'break_${slotPointer.millisecondsSinceEpoch}',
              title: 'Short Break ☕',
              startTime: slotPointer,
              endTime: slotPointer.add(Duration(minutes: breakDur)),
              category: 'Personal',
              type: 'break',
            ));
            slotPointer = slotPointer.add(Duration(minutes: breakDur));
            consecutiveWorkMinutes = 0;
          }

          taskIndex++;
        } else if (remainingSlotMin >= 15) {
          scheduledTasks.add(ScheduleEntryModel(
            id: 'task_${task.id}',
            title: task.title,
            startTime: slotPointer,
            endTime: slotPointer.add(Duration(minutes: remainingSlotMin)),
            category: task.category,
            type: 'task',
            taskId: task.id,
            priority: task.priority,
          ));
          slotPointer = slotPointer.add(Duration(minutes: remainingSlotMin));
          taskIndex++;
        } else {
          break;
        }
      }
    }

    while (taskIndex < sortedTasks.length) {
      final task = sortedTasks[taskIndex];
      postponed.add(ScheduleEntryModel(
        id: 'task_${task.id}',
        title: task.title,
        startTime: now,
        endTime: now.add(Duration(minutes: s.focusDuration)),
        category: task.category,
        type: 'task',
        taskId: task.id,
        priority: task.priority,
      ));
      taskIndex++;
    }

    // ── 10. Goal sessions ────────────────────────────────────────────────
    final goalSessions = _buildGoalSessions(s, effectiveDinnerTime, sleepTime);

    // ── 11. Evening routine ───────────────────────────────────────────────
    currentTime = effectiveDinnerTime;
    if (s.dinnerMinutes > 0) {
      addBlock('dinner_block', 'Dinner 🍽️', s.dinnerMinutes, 'Health', 'meal');
    }

    // Reading
    if (s.readingMinutes > 0) {
      final rem = sleepTime.difference(currentTime).inMinutes;
      if (rem > s.readingMinutes + 45) {
        addBlock('reading_block', 'Evening Reading 📖', s.readingMinutes,
            'Personal', 'task');
      }
    }

    // Family time
    if (s.familyTimeMinutes > 0) {
      final rem = sleepTime.difference(currentTime).inMinutes;
      if (rem > s.familyTimeMinutes + 30) {
        addBlock('family_block', 'Family Time ❤️', s.familyTimeMinutes,
            'Personal', 'task');
      }
    }

    // Wind down
    final rem = sleepTime.difference(currentTime).inMinutes;
    if (rem > 20) {
      addBlock('wind_down', 'Plan Tomorrow & Wind Down 📝', 15, 'Personal',
          'reminder');
    }

    // Sleep preparation reminder
    if (s.remindSleep) {
      final rem2 = sleepTime.difference(currentTime).inMinutes;
      if (rem2 > 0) {
        addBlock('sleep_prep', 'Prepare for Sleep 🌙', rem2.clamp(5, 15),
            'Health', 'reminder');
      }
    }

    // ── 12. Merge all and sort ────────────────────────────────────────────
    final List<ScheduleEntryModel> finalTimeline = [
      ...generated,
      ...scheduledTasks,
      ...goalSessions,
      for (var comp in completedEntries.values) comp,
      sleepBlock,
    ];

    finalTimeline.sort((a, b) => a.startTime.compareTo(b.startTime));

    // Remove true duplicates (same id)
    final seen = <String>{};
    final deduped = finalTimeline.where((e) => seen.add(e.id)).toList();

    return ScheduleResult(schedule: deduped, postponed: postponed);
  }

  List<ScheduleEntryModel> _buildGoalSessions(
    PlannerSettingsModel s,
    DateTime afterTime,
    DateTime beforeTime,
  ) {
    const goalSessionMap = {
      'Learn Programming': ('Coding Practice 👨‍💻', 'Study', 60, 'task'),
      'Improve Coding': ('Coding Practice 👨‍💻', 'Study', 60, 'task'),
      'Learn AI': ('AI Study Session 🤖', 'Study', 60, 'task'),
      'Prepare for Exams': ('Exam Preparation 📚', 'Study', 90, 'task'),
      'Reading': ('Reading Session 📖', 'Personal', 30, 'task'),
      'Meditation': ('Meditation Practice 🧘', 'Personal', 20, 'task'),
      'Gym': ('Gym Workout 🏋️', 'Fitness', 60, 'task'),
      'Weight Loss': ('Cardio / Run 🏃', 'Fitness', 45, 'task'),
      'Gain Muscle': ('Strength Training 💪', 'Fitness', 60, 'task'),
      'Personal Projects': ('Personal Project Work 🚀', 'Work', 60, 'task'),
      'Reduce Screen Time': ('Digital Detox / Walk 🌿', 'Health', 30, 'task'),
      'Improve Sleep': ('Wind Down Routine 🌙', 'Personal', 20, 'reminder'),
    };

    final sessions = <ScheduleEntryModel>[];
    var pointer = afterTime;

    for (final goal in s.goals) {
      final entry = goalSessionMap[goal] ??
          (
            '${goal.trim()} Session',
            _categoryForCustomGoal(goal),
            s.focusDuration.clamp(20, 90).toInt(),
            'task',
          );
      final (title, category, duration, type) = entry;
      final end = pointer.add(Duration(minutes: duration));
      if (end.isAfter(beforeTime)) break;

      sessions.add(ScheduleEntryModel(
        id: 'goal_${goal.replaceAll(' ', '_')}_${pointer.millisecondsSinceEpoch}',
        title: title,
        startTime: pointer,
        endTime: end,
        category: category,
        type: type,
        priority: 'Medium',
      ));
      pointer = end;
    }

    return sessions;
  }

  String _categoryForCustomGoal(String goal) {
    final value = goal.toLowerCase();
    if (['study', 'exam', 'learn', 'course', 'code', 'program']
        .any(value.contains)) {
      return 'Study';
    }
    if (['gym', 'fitness', 'workout', 'run', 'muscle', 'weight']
        .any(value.contains)) {
      return 'Fitness';
    }
    if (['work', 'career', 'project', 'business'].any(value.contains)) {
      return 'Work';
    }
    if (['health', 'sleep', 'meditat', 'therapy'].any(value.contains)) {
      return 'Health';
    }
    return 'Personal';
  }
}

class ScheduleResult {
  final List<ScheduleEntryModel> schedule;
  final List<ScheduleEntryModel> postponed;

  const ScheduleResult({required this.schedule, required this.postponed});
}
