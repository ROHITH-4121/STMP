/// Notification data model.
///
/// Represents a scheduled or delivered notification in the app.
/// Designed to be serializable for future backend sync.
class NotificationModel {
  final int id;
  final String title;
  final String body;
  final DateTime? scheduledAt;
  final String type; // 'instant', 'scheduled', 'reminder', 'planner'
  final String? taskId;
  final bool isDelivered;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.scheduledAt,
    this.type = 'instant',
    this.taskId,
    this.isDelivered = false,
    required this.createdAt,
  });

  // ── JSON serialization ────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'scheduledAt': scheduledAt?.toIso8601String(),
        'type': type,
        'taskId': taskId,
        'isDelivered': isDelivered,
        'createdAt': createdAt.toIso8601String(),
      };

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: json['id'] as int,
        title: json['title'] as String,
        body: json['body'] as String,
        scheduledAt: json['scheduledAt'] != null
            ? DateTime.tryParse(json['scheduledAt'] as String)
            : null,
        type: json['type'] as String? ?? 'instant',
        taskId: json['taskId'] as String?,
        isDelivered: json['isDelivered'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  NotificationModel copyWith({
    int? id,
    String? title,
    String? body,
    DateTime? scheduledAt,
    String? type,
    String? taskId,
    bool? isDelivered,
    DateTime? createdAt,
  }) =>
      NotificationModel(
        id: id ?? this.id,
        title: title ?? this.title,
        body: body ?? this.body,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        type: type ?? this.type,
        taskId: taskId ?? this.taskId,
        isDelivered: isDelivered ?? this.isDelivered,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  String toString() => 'NotificationModel(id: $id, title: $title, type: $type)';
}
