/// Reminder model for task and habit notifications.
///
/// Encapsulates reminder type, time, repeat rule, and voice settings.
class ReminderModel {
  final String id;
  final String taskId;
  final DateTime scheduledTime;
  final String reminderType; // one-time, daily, weekly, monthly, custom, birthday
  final bool isEnabled;
  final bool voiceEnabled;

  const ReminderModel({
    required this.id,
    required this.taskId,
    required this.scheduledTime,
    this.reminderType = 'one-time',
    this.isEnabled = true,
    this.voiceEnabled = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'taskId': taskId,
        'scheduledTime': scheduledTime.toIso8601String(),
        'reminderType': reminderType,
        'isEnabled': isEnabled,
        'voiceEnabled': voiceEnabled,
      };

  factory ReminderModel.fromJson(Map<String, dynamic> json) => ReminderModel(
        id: json['id'] as String? ?? '',
        taskId: json['taskId'] as String? ?? '',
        scheduledTime: DateTime.tryParse(json['scheduledTime'] as String? ?? '') ?? DateTime.now(),
        reminderType: json['reminderType'] as String? ?? 'one-time',
        isEnabled: json['isEnabled'] as bool? ?? true,
        voiceEnabled: json['voiceEnabled'] as bool? ?? true,
      );

  ReminderModel copyWith({
    String? id,
    String? taskId,
    DateTime? scheduledTime,
    String? reminderType,
    bool? isEnabled,
    bool? voiceEnabled,
  }) =>
      ReminderModel(
        id: id ?? this.id,
        taskId: taskId ?? this.taskId,
        scheduledTime: scheduledTime ?? this.scheduledTime,
        reminderType: reminderType ?? this.reminderType,
        isEnabled: isEnabled ?? this.isEnabled,
        voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          taskId == other.taskId &&
          scheduledTime == other.scheduledTime &&
          reminderType == other.reminderType &&
          isEnabled == other.isEnabled &&
          voiceEnabled == other.voiceEnabled;

  @override
  int get hashCode =>
      id.hashCode ^
      taskId.hashCode ^
      scheduledTime.hashCode ^
      reminderType.hashCode ^
      isEnabled.hashCode ^
      voiceEnabled.hashCode;
}
