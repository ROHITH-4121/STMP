/// Habit tracking model for AI health & daily routine tracking.
class HabitModel {
  final String id;
  final String title;
  final String category;
  final int targetMinutes;
  final int completedStreakDays;
  final bool isCompletedToday;

  const HabitModel({
    required this.id,
    required this.title,
    this.category = 'Health',
    this.targetMinutes = 30,
    this.completedStreakDays = 0,
    this.isCompletedToday = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'targetMinutes': targetMinutes,
        'completedStreakDays': completedStreakDays,
        'isCompletedToday': isCompletedToday,
      };

  factory HabitModel.fromJson(Map<String, dynamic> json) => HabitModel(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? 'Health',
        targetMinutes: json['targetMinutes'] as int? ?? 30,
        completedStreakDays: json['completedStreakDays'] as int? ?? 0,
        isCompletedToday: json['isCompletedToday'] as bool? ?? false,
      );

  HabitModel copyWith({
    String? id,
    String? title,
    String? category,
    int? targetMinutes,
    int? completedStreakDays,
    bool? isCompletedToday,
  }) =>
      HabitModel(
        id: id ?? this.id,
        title: title ?? this.title,
        category: category ?? this.category,
        targetMinutes: targetMinutes ?? this.targetMinutes,
        completedStreakDays: completedStreakDays ?? this.completedStreakDays,
        isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          category == other.category &&
          targetMinutes == other.targetMinutes &&
          completedStreakDays == other.completedStreakDays &&
          isCompletedToday == other.isCompletedToday;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      category.hashCode ^
      targetMinutes.hashCode ^
      completedStreakDays.hashCode ^
      isCompletedToday.hashCode;
}
