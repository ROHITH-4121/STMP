/// A single entry in the AI-generated daily schedule.
///
/// Extracted from [PlannerProvider] so it can be serialised and later
/// synchronised with the Django backend's schedule endpoints.
class ScheduleEntryModel {
  final String id;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final String category; // Routine, Health, Work, Study, Personal, Fitness, Shopping, Home
  final String type;     // sleep, meal, commute, work_session, task, break, reminder, wake_up
  final bool isCompleted;
  final String? taskId;
  final String priority;
  final String difficulty;

  const ScheduleEntryModel({
    required this.id,
    required this.title,
    required this.startTime,
    required this.endTime,
    required this.category,
    required this.type,
    this.isCompleted = false,
    this.taskId,
    this.priority = 'Medium',
    this.difficulty = 'Medium',
  });

  // ── JSON serialization ────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'category': category,
        'type': type,
        'isCompleted': isCompleted,
        'taskId': taskId,
        'priority': priority,
        'difficulty': difficulty,
      };

  factory ScheduleEntryModel.fromJson(Map<String, dynamic> json) =>
      ScheduleEntryModel(
        id: json['id'] as String,
        title: json['title'] as String,
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: DateTime.parse(json['endTime'] as String),
        category: json['category'] as String? ?? 'General',
        type: json['type'] as String? ?? 'task',
        isCompleted: json['isCompleted'] as bool? ?? false,
        taskId: json['taskId'] as String?,
        priority: json['priority'] as String? ?? 'Medium',
        difficulty: json['difficulty'] as String? ?? 'Medium',
      );

  ScheduleEntryModel copyWith({
    String? id,
    String? title,
    DateTime? startTime,
    DateTime? endTime,
    String? category,
    String? type,
    bool? isCompleted,
    String? taskId,
    String? priority,
    String? difficulty,
  }) =>
      ScheduleEntryModel(
        id: id ?? this.id,
        title: title ?? this.title,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        category: category ?? this.category,
        type: type ?? this.type,
        isCompleted: isCompleted ?? this.isCompleted,
        taskId: taskId ?? this.taskId,
        priority: priority ?? this.priority,
        difficulty: difficulty ?? this.difficulty,
      );

  /// Duration of this entry.
  Duration get duration => endTime.difference(startTime);

  /// Duration in minutes.
  int get durationMinutes => duration.inMinutes;

  @override
  String toString() =>
      'ScheduleEntry(id: $id, title: $title, type: $type, completed: $isCompleted)';
}
