import 'package:hive/hive.dart';

part 'task_model.g.dart';

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String description;

  @HiveField(3)
  DateTime dueDate;

  @HiveField(4)
  String priority; // High, Medium, Low

  @HiveField(5)
  String category;

  @HiveField(6)
  bool isCompleted;

  @HiveField(7)
  DateTime createdAt;

  @HiveField(8)
  String notes;

  @HiveField(9)
  String reminderType; // one-time, daily, weekly, monthly, custom, birthday, anniversary, none

  @HiveField(10)
  bool hasReminder;

  Task({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDate,
    this.priority = 'Medium',
    this.category = 'General',
    this.isCompleted = false,
    required this.createdAt,
    this.notes = '',
    this.reminderType = 'none',
    this.hasReminder = false,
  });

  // ── JSON serialization (for REST API readiness) ───────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'dueDate': dueDate.toIso8601String(),
        'priority': priority,
        'category': category,
        'isCompleted': isCompleted,
        'createdAt': createdAt.toIso8601String(),
        'notes': notes,
        'reminderType': reminderType,
        'hasReminder': hasReminder,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        dueDate: DateTime.tryParse(json['dueDate'] as String? ?? '') ?? DateTime.now(),
        priority: json['priority'] as String? ?? 'Medium',
        category: json['category'] as String? ?? 'General',
        isCompleted: json['isCompleted'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        notes: json['notes'] as String? ?? '',
        reminderType: json['reminderType'] as String? ?? 'none',
        hasReminder: json['hasReminder'] as bool? ?? false,
      );

  /// Returns a copy of this Task with the given fields replaced.
  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    String? category,
    bool? isCompleted,
    DateTime? createdAt,
    String? notes,
    String? reminderType,
    bool? hasReminder,
  }) =>
      Task(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        dueDate: dueDate ?? this.dueDate,
        priority: priority ?? this.priority,
        category: category ?? this.category,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt ?? this.createdAt,
        notes: notes ?? this.notes,
        reminderType: reminderType ?? this.reminderType,
        hasReminder: hasReminder ?? this.hasReminder,
      );

  @override
  String toString() => 'Task(id: $id, title: $title, priority: $priority)';
}
