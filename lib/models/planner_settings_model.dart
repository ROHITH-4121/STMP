/// AI Planner user preferences model — extended for full lifestyle coaching.
///
/// Serialized and synchronized with the Django backend.
class PlannerSettingsModel {
  // ── Personal Info ──────────────────────────────────────────────────────
  String nickname;
  String occupation;
  String userType; // student | professional | freelancer | other
  String timezoneStr;

  String get displayName => nickname.isNotEmpty
      ? nickname
      : (occupation.isNotEmpty ? occupation : 'Champion');

  // ── Daily Times ───────────────────────────────────────────────────────
  String wakeUpTime;
  String sleepTime;
  String leaveTime;
  String returnTime;

  // ── Work Settings ─────────────────────────────────────────────────────
  String workMode;
  bool workOnWeekends;
  List<int> workingDays; // 1=Mon ... 7=Sun
  int commuteMinutes;

  // ── Meal Durations ───────────────────────────────────────────────────
  int breakfastMinutes;
  int lunchMinutes;
  int dinnerMinutes;

  // ── Morning Prep ──────────────────────────────────────────────────────
  int bathMinutes;
  int readyMinutes;

  // ── Lifestyle Durations ───────────────────────────────────────────────
  int exerciseMinutes;
  int meditationMinutes;
  int readingMinutes;
  int entertainmentMinutes;
  int familyTimeMinutes;

  // ── Coaching Reminders ────────────────────────────────────────────────
  bool remindWater;
  bool remindStretching;
  bool remindExercise;
  bool remindMedication;
  bool remindSleep;

  // ── Productivity Blueprint ────────────────────────────────────────────
  String peakProductivity;
  int focusDuration;
  int breakDuration;

  // ── Goals ─────────────────────────────────────────────────────────────
  List<String> goals;

  PlannerSettingsModel({
    this.nickname = '',
    this.occupation = '',
    this.userType = 'professional',
    this.timezoneStr = 'UTC',
    this.wakeUpTime = '06:00',
    this.sleepTime = '22:30',
    this.leaveTime = '08:30',
    this.returnTime = '17:30',
    this.workMode = 'Office',
    this.workOnWeekends = false,
    List<int>? workingDays,
    this.commuteMinutes = 30,
    this.breakfastMinutes = 30,
    this.lunchMinutes = 45,
    this.dinnerMinutes = 45,
    this.bathMinutes = 20,
    this.readyMinutes = 15,
    this.exerciseMinutes = 45,
    this.meditationMinutes = 15,
    this.readingMinutes = 30,
    this.entertainmentMinutes = 60,
    this.familyTimeMinutes = 60,
    this.remindWater = true,
    this.remindStretching = true,
    this.remindExercise = true,
    this.remindMedication = false,
    this.remindSleep = true,
    this.peakProductivity = 'Morning',
    this.focusDuration = 45,
    this.breakDuration = 10,
    List<String>? goals,
  })  : workingDays = workingDays ?? [1, 2, 3, 4, 5],
        goals = goals ?? [];

  // ── JSON serialization ────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'occupation': occupation,
        'userType': userType,
        'timezoneStr': timezoneStr,
        'wakeUpTime': wakeUpTime,
        'sleepTime': sleepTime,
        'leaveTime': leaveTime,
        'returnTime': returnTime,
        'workMode': workMode,
        'workOnWeekends': workOnWeekends,
        'workingDays': workingDays,
        'commuteMinutes': commuteMinutes,
        'breakfastMinutes': breakfastMinutes,
        'lunchMinutes': lunchMinutes,
        'dinnerMinutes': dinnerMinutes,
        'bathMinutes': bathMinutes,
        'readyMinutes': readyMinutes,
        'exerciseMinutes': exerciseMinutes,
        'meditationMinutes': meditationMinutes,
        'readingMinutes': readingMinutes,
        'entertainmentMinutes': entertainmentMinutes,
        'familyTimeMinutes': familyTimeMinutes,
        'remindWater': remindWater,
        'remindStretching': remindStretching,
        'remindExercise': remindExercise,
        'remindMedication': remindMedication,
        'remindSleep': remindSleep,
        'peakProductivity': peakProductivity,
        'focusDuration': focusDuration,
        'breakDuration': breakDuration,
        'goals': goals,
      };

  factory PlannerSettingsModel.fromJson(Map<String, dynamic> json) =>
      PlannerSettingsModel(
        nickname: json['nickname'] as String? ?? (json['occupation'] as String? ?? ''),
        occupation: json['occupation'] as String? ?? '',
        userType: json['userType'] as String? ?? 'professional',
        timezoneStr: json['timezoneStr'] as String? ?? 'UTC',
        wakeUpTime: _parseTimeStr(json['wakeUpTime']) ?? '06:00',
        sleepTime: _parseTimeStr(json['sleepTime']) ?? '22:30',
        leaveTime: _parseTimeStr(json['leaveTime']) ?? '08:30',
        returnTime: _parseTimeStr(json['returnTime']) ?? '17:30',
        workMode: json['workMode'] as String? ?? 'Office',
        workOnWeekends: json['workOnWeekends'] as bool? ?? false,
        workingDays: List<int>.from(json['workingDays'] as List? ?? [1, 2, 3, 4, 5]),
        commuteMinutes: json['commuteMinutes'] as int? ?? 30,
        breakfastMinutes: json['breakfastMinutes'] as int? ?? 30,
        lunchMinutes: json['lunchMinutes'] as int? ?? 45,
        dinnerMinutes: json['dinnerMinutes'] as int? ?? 45,
        bathMinutes: json['bathMinutes'] as int? ?? 20,
        readyMinutes: json['readyMinutes'] as int? ?? 15,
        exerciseMinutes: json['exerciseMinutes'] as int? ?? 45,
        meditationMinutes: json['meditationMinutes'] as int? ?? 15,
        readingMinutes: json['readingMinutes'] as int? ?? 30,
        entertainmentMinutes: json['entertainmentMinutes'] as int? ?? 60,
        familyTimeMinutes: json['familyTimeMinutes'] as int? ?? 60,
        remindWater: json['remindWater'] as bool? ?? true,
        remindStretching: json['remindStretching'] as bool? ?? true,
        remindExercise: json['remindExercise'] as bool? ?? true,
        remindMedication: json['remindMedication'] as bool? ?? false,
        remindSleep: json['remindSleep'] as bool? ?? true,
        peakProductivity: json['peakProductivity'] as String? ?? 'Morning',
        focusDuration: json['focusDuration'] as int? ?? 45,
        breakDuration: json['breakDuration'] as int? ?? 10,
        goals: List<String>.from(json['goals'] as List? ?? []),
      );

  /// Handle both "HH:MM" and "HH:MM:SS" (from Django TimeField)
  static String? _parseTimeStr(dynamic val) {
    if (val == null) return null;
    final s = val.toString();
    if (s.length >= 5) return s.substring(0, 5); // "HH:MM"
    return null;
  }

  PlannerSettingsModel copyWith({
    String? nickname,
    String? occupation,
    String? userType,
    String? timezoneStr,
    String? wakeUpTime,
    String? sleepTime,
    String? leaveTime,
    String? returnTime,
    String? workMode,
    bool? workOnWeekends,
    List<int>? workingDays,
    int? commuteMinutes,
    int? breakfastMinutes,
    int? lunchMinutes,
    int? dinnerMinutes,
    int? bathMinutes,
    int? readyMinutes,
    int? exerciseMinutes,
    int? meditationMinutes,
    int? readingMinutes,
    int? entertainmentMinutes,
    int? familyTimeMinutes,
    bool? remindWater,
    bool? remindStretching,
    bool? remindExercise,
    bool? remindMedication,
    bool? remindSleep,
    String? peakProductivity,
    int? focusDuration,
    int? breakDuration,
    List<String>? goals,
  }) =>
      PlannerSettingsModel(
        nickname: nickname ?? this.nickname,
        occupation: occupation ?? this.occupation,
        userType: userType ?? this.userType,
        timezoneStr: timezoneStr ?? this.timezoneStr,
        wakeUpTime: wakeUpTime ?? this.wakeUpTime,
        sleepTime: sleepTime ?? this.sleepTime,
        leaveTime: leaveTime ?? this.leaveTime,
        returnTime: returnTime ?? this.returnTime,
        workMode: workMode ?? this.workMode,
        workOnWeekends: workOnWeekends ?? this.workOnWeekends,
        workingDays: workingDays ?? this.workingDays,
        commuteMinutes: commuteMinutes ?? this.commuteMinutes,
        breakfastMinutes: breakfastMinutes ?? this.breakfastMinutes,
        lunchMinutes: lunchMinutes ?? this.lunchMinutes,
        dinnerMinutes: dinnerMinutes ?? this.dinnerMinutes,
        bathMinutes: bathMinutes ?? this.bathMinutes,
        readyMinutes: readyMinutes ?? this.readyMinutes,
        exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
        meditationMinutes: meditationMinutes ?? this.meditationMinutes,
        readingMinutes: readingMinutes ?? this.readingMinutes,
        entertainmentMinutes: entertainmentMinutes ?? this.entertainmentMinutes,
        familyTimeMinutes: familyTimeMinutes ?? this.familyTimeMinutes,
        remindWater: remindWater ?? this.remindWater,
        remindStretching: remindStretching ?? this.remindStretching,
        remindExercise: remindExercise ?? this.remindExercise,
        remindMedication: remindMedication ?? this.remindMedication,
        remindSleep: remindSleep ?? this.remindSleep,
        peakProductivity: peakProductivity ?? this.peakProductivity,
        focusDuration: focusDuration ?? this.focusDuration,
        breakDuration: breakDuration ?? this.breakDuration,
        goals: goals ?? this.goals,
      );

  static PlannerSettingsModel get defaults => PlannerSettingsModel();
}
