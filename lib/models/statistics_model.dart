/// Productivity and analytics report model.
class StatisticsModel {
  final int productivityScore;
  final int tasksCompleted;
  final int pendingTasks;
  final int focusMinutes;
  final int breakMinutes;
  final int healthScore;
  final int waterIntakeMl;
  final List<String> suggestions;
  final DateTime date;

  const StatisticsModel({
    required this.productivityScore,
    required this.tasksCompleted,
    required this.pendingTasks,
    required this.focusMinutes,
    required this.breakMinutes,
    required this.healthScore,
    required this.waterIntakeMl,
    this.suggestions = const [],
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'productivityScore': productivityScore,
        'tasksCompleted': tasksCompleted,
        'pendingTasks': pendingTasks,
        'focusMinutes': focusMinutes,
        'breakMinutes': breakMinutes,
        'healthScore': healthScore,
        'waterIntakeMl': waterIntakeMl,
        'suggestions': suggestions,
        'date': date.toIso8601String(),
      };

  factory StatisticsModel.fromJson(Map<String, dynamic> json) => StatisticsModel(
        productivityScore: json['productivityScore'] as int? ?? 0,
        tasksCompleted: json['tasksCompleted'] as int? ?? 0,
        pendingTasks: json['pendingTasks'] as int? ?? 0,
        focusMinutes: json['focusMinutes'] as int? ?? 0,
        breakMinutes: json['breakMinutes'] as int? ?? 0,
        healthScore: json['healthScore'] as int? ?? 0,
        waterIntakeMl: json['waterIntakeMl'] as int? ?? 0,
        suggestions: List<String>.from(json['suggestions'] as List? ?? []),
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      );

  StatisticsModel copyWith({
    int? productivityScore,
    int? tasksCompleted,
    int? pendingTasks,
    int? focusMinutes,
    int? breakMinutes,
    int? healthScore,
    int? waterIntakeMl,
    List<String>? suggestions,
    DateTime? date,
  }) =>
      StatisticsModel(
        productivityScore: productivityScore ?? this.productivityScore,
        tasksCompleted: tasksCompleted ?? this.tasksCompleted,
        pendingTasks: pendingTasks ?? this.pendingTasks,
        focusMinutes: focusMinutes ?? this.focusMinutes,
        breakMinutes: breakMinutes ?? this.breakMinutes,
        healthScore: healthScore ?? this.healthScore,
        waterIntakeMl: waterIntakeMl ?? this.waterIntakeMl,
        suggestions: suggestions ?? this.suggestions,
        date: date ?? this.date,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatisticsModel &&
          runtimeType == other.runtimeType &&
          productivityScore == other.productivityScore &&
          tasksCompleted == other.tasksCompleted &&
          pendingTasks == other.pendingTasks &&
          focusMinutes == other.focusMinutes &&
          breakMinutes == other.breakMinutes &&
          healthScore == other.healthScore &&
          waterIntakeMl == other.waterIntakeMl &&
          date == other.date;

  @override
  int get hashCode =>
      productivityScore.hashCode ^
      tasksCompleted.hashCode ^
      pendingTasks.hashCode ^
      focusMinutes.hashCode ^
      breakMinutes.hashCode ^
      healthScore.hashCode ^
      waterIntakeMl.hashCode ^
      date.hashCode;
}
