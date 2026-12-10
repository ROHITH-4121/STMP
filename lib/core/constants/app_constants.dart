/// Application-wide constants.
///
/// Centralises every magic number and string used throughout the app.
/// UI code should reference these constants rather than hardcoding values.
class AppConstants {
  AppConstants._();

  // ── Task Priorities ───────────────────────────────────────────────────
  static const String priorityHigh = 'High';
  static const String priorityMedium = 'Medium';
  static const String priorityLow = 'Low';

  static const List<String> priorities = [priorityHigh, priorityMedium, priorityLow];

  // ── Task Categories ───────────────────────────────────────────────────
  static const String categoryGeneral = 'General';
  static const String categoryWork = 'Work';
  static const String categoryStudy = 'Study';
  static const String categoryPersonal = 'Personal';
  static const String categoryHealth = 'Health';
  static const String categoryFitness = 'Fitness';
  static const String categoryShopping = 'Shopping';
  static const String categoryHome = 'Home';
  static const String categoryFinance = 'Finance';
  static const String categoryBirthday = 'Birthday';

  static const List<String> categories = [
    categoryGeneral,
    categoryWork,
    categoryStudy,
    categoryPersonal,
    categoryHealth,
    categoryFitness,
    categoryShopping,
    categoryHome,
    categoryFinance,
    categoryBirthday,
  ];

  // ── Reminder Types ────────────────────────────────────────────────────
  static const String reminderNone = 'none';
  static const String reminderOneTime = 'one-time';
  static const String reminderDaily = 'daily';
  static const String reminderWeekly = 'weekly';
  static const String reminderMonthly = 'monthly';
  static const String reminderCustom = 'custom';
  static const String reminderBirthday = 'birthday';
  static const String reminderAnniversary = 'anniversary';

  static const List<String> reminderTypes = [
    reminderNone,
    reminderOneTime,
    reminderDaily,
    reminderWeekly,
    reminderMonthly,
    reminderCustom,
    reminderBirthday,
    reminderAnniversary,
  ];

  // ── Work Modes ────────────────────────────────────────────────────────
  static const String workModeOffice = 'Office';
  static const String workModeCollege = 'College';
  static const String workModeRemote = 'Remote';
  static const String workModeHybrid = 'Hybrid';

  static const List<String> workModes = [
    workModeOffice,
    workModeCollege,
    workModeRemote,
    workModeHybrid,
  ];

  // ── Peak Productivity Times ───────────────────────────────────────────
  static const String peakMorning = 'Morning';
  static const String peakAfternoon = 'Afternoon';
  static const String peakEvening = 'Evening';

  // ── Supported Languages ───────────────────────────────────────────────
  static const List<String> supportedLanguages = [
    'English',
    'Spanish',
    'French',
    'German',
    'Hindi',
    'Arabic',
  ];

  // ── Supported Time Zones ──────────────────────────────────────────────
  static const List<String> supportedTimezones = [
    'Asia/Kolkata',
    'America/New_York',
    'America/Los_Angeles',
    'Europe/London',
    'Europe/Paris',
    'Asia/Tokyo',
    'Asia/Dubai',
    'Australia/Sydney',
  ];

  // ── Default Values ────────────────────────────────────────────────────
  static const String defaultTimeFormat = '12';
  static const String defaultDateFormat = 'MM/dd/yyyy';
  static const String defaultWeekStartsOn = 'Monday';
  static const String defaultTimezone = 'Asia/Kolkata';
  static const String defaultLanguage = 'English';
  static const int defaultSnoozeMinutes = 10;
  static const String defaultAiPersonality = 'Balanced';
  static const String defaultAiSuggestionLevel = 'Medium';

  // ── Planner Defaults ──────────────────────────────────────────────────
  static const String defaultWakeUpTime = '06:00';
  static const String defaultSleepTime = '22:30';
  static const String defaultLeaveTime = '08:30';
  static const String defaultReturnTime = '17:30';
  static const int defaultFocusDurationMin = 45;
  static const int defaultBreakDurationMin = 10;
  static const int defaultCommuteMin = 30;
  static const int defaultBreakfastMin = 30;
  static const int defaultLunchMin = 45;
  static const int defaultDinnerMin = 45;
  static const int defaultBathMin = 20;
  static const int defaultReadyMin = 15;
  static const int defaultExerciseMin = 45;
  static const int defaultMeditationMin = 15;
  static const int defaultReadingMin = 30;
  static const int defaultEntertainmentMin = 60;
  static const int defaultFamilyTimeMin = 60;

  // ── UI Constants ──────────────────────────────────────────────────────
  static const double defaultFontScale = 1.0;
  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.4;
  static const double defaultCornerRadius = 16.0;
  static const double minCornerRadius = 0.0;
  static const double maxCornerRadius = 32.0;

  // ── Notification IDs ──────────────────────────────────────────────────
  static const int instantNotificationId = 0;
  static const int plannerNotificationIdStart = 100;
  static const int plannerNotificationIdEnd = 200;

  // ── Backup ────────────────────────────────────────────────────────────
  static const String backupVersion = '2.0';
  static const int autoBackupIntervalHours = 24;
  static const String backupFolderName = 'STM_Backups';
  static const String backupFilePrefix = 'stm_backup_';
  static const String taskExportFilePrefix = 'stm_tasks_';

  // ── AI Keywords ───────────────────────────────────────────────────────
  static const List<String> highPriorityKeywords = [
    'exam', 'assignment', 'project', 'urgent', 'meeting',
    'deadline', 'interview', 'important', 'asap',
  ];

  static const List<String> lowPriorityKeywords = [
    'shopping', 'movie', 'travel', 'music', 'game', 'chill', 'hobby',
  ];

  static const List<String> delayPatternKeywords = [
    'gym', 'workout', 'exercise', 'breakfast', 'meditation',
  ];

  // ── Water Intake ──────────────────────────────────────────────────────
  static const int waterIncrementMl = 250;
  static const int dailyWaterGoalMl = 2000;

  // ── Sample Task Keys ─────────────────────────────────────────────────
  static const String sampleTask1Id = 'sample_1';
  static const String sampleTask2Id = 'sample_2';
  static const String sampleTask3Id = 'sample_3';
}
