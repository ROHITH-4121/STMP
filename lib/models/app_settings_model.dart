import '../core/constants/app_constants.dart';

/// Strongly-typed model for all application settings.
///
/// Replaces the ad-hoc Hive key-value pattern so settings are typed,
/// have clear defaults, and can be easily synchronised with the backend.
class AppSettingsModel {
  // ── Theme ─────────────────────────────────────────────────────────────
  final int brightnessModeIndex; // 0=light, 1=dark, 2=system
  final int colorThemeIndex;
  final double fontSize;
  final double cornerRadius;
  final double animationSpeed;
  final bool compactMode;
  final bool gridView;

  // ── Notifications ─────────────────────────────────────────────────────
  final bool notificationsEnabled;
  final bool vibrationEnabled;
  final int snoozeMinutes;

  // ── Voice ─────────────────────────────────────────────────────────────
  final bool voiceEnabled;
  final String voiceGender; // 'female', 'male', 'system'
  final double voiceRate;
  final double voicePitch;
  final double voiceVolume;

  // ── AI ────────────────────────────────────────────────────────────────
  final bool aiAutoSchedule;
  final bool aiAutoPrioritize;
  final bool aiSmartNotifications;
  final String aiPersonality;
  final String aiSuggestionLevel;

  // ── Backup ────────────────────────────────────────────────────────────
  final bool autoBackupEnabled;

  const AppSettingsModel({
    // Theme defaults
    this.brightnessModeIndex = 1,
    this.colorThemeIndex = 0,
    this.fontSize = AppConstants.defaultFontScale,
    this.cornerRadius = AppConstants.defaultCornerRadius,
    this.animationSpeed = 1.0,
    this.compactMode = false,
    this.gridView = false,
    // Notification defaults
    this.notificationsEnabled = true,
    this.vibrationEnabled = true,
    this.snoozeMinutes = AppConstants.defaultSnoozeMinutes,
    // Voice defaults
    this.voiceEnabled = true,
    this.voiceGender = 'system',
    this.voiceRate = 0.5,
    this.voicePitch = 1.0,
    this.voiceVolume = 0.8,
    // AI defaults
    this.aiAutoSchedule = true,
    this.aiAutoPrioritize = true,
    this.aiSmartNotifications = true,
    this.aiPersonality = AppConstants.defaultAiPersonality,
    this.aiSuggestionLevel = AppConstants.defaultAiSuggestionLevel,
    // Backup defaults
    this.autoBackupEnabled = false,
  });

  // ── JSON serialization ────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'brightnessModeIndex': brightnessModeIndex,
        'colorThemeIndex': colorThemeIndex,
        'fontSize': fontSize,
        'cornerRadius': cornerRadius,
        'animationSpeed': animationSpeed,
        'compactMode': compactMode,
        'gridView': gridView,
        'notificationsEnabled': notificationsEnabled,
        'vibrationEnabled': vibrationEnabled,
        'snoozeMinutes': snoozeMinutes,
        'voiceEnabled': voiceEnabled,
        'voiceGender': voiceGender,
        'voiceRate': voiceRate,
        'voicePitch': voicePitch,
        'voiceVolume': voiceVolume,
        'aiAutoSchedule': aiAutoSchedule,
        'aiAutoPrioritize': aiAutoPrioritize,
        'aiSmartNotifications': aiSmartNotifications,
        'aiPersonality': aiPersonality,
        'aiSuggestionLevel': aiSuggestionLevel,
        'autoBackupEnabled': autoBackupEnabled,
      };

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) =>
      AppSettingsModel(
        brightnessModeIndex: json['brightnessModeIndex'] as int? ?? 1,
        colorThemeIndex: json['colorThemeIndex'] as int? ?? 0,
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? AppConstants.defaultFontScale,
        cornerRadius: (json['cornerRadius'] as num?)?.toDouble() ?? AppConstants.defaultCornerRadius,
        animationSpeed: (json['animationSpeed'] as num?)?.toDouble() ?? 1.0,
        compactMode: json['compactMode'] as bool? ?? false,
        gridView: json['gridView'] as bool? ?? false,
        notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
        vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
        snoozeMinutes: json['snoozeMinutes'] as int? ?? AppConstants.defaultSnoozeMinutes,
        voiceEnabled: json['voiceEnabled'] as bool? ?? true,
        voiceGender: json['voiceGender'] as String? ?? 'system',
        voiceRate: (json['voiceRate'] as num?)?.toDouble() ?? 0.5,
        voicePitch: (json['voicePitch'] as num?)?.toDouble() ?? 1.0,
        voiceVolume: (json['voiceVolume'] as num?)?.toDouble() ?? 0.8,
        aiAutoSchedule: json['aiAutoSchedule'] as bool? ?? true,
        aiAutoPrioritize: json['aiAutoPrioritize'] as bool? ?? true,
        aiSmartNotifications: json['aiSmartNotifications'] as bool? ?? true,
        aiPersonality: json['aiPersonality'] as String? ?? AppConstants.defaultAiPersonality,
        aiSuggestionLevel: json['aiSuggestionLevel'] as String? ?? AppConstants.defaultAiSuggestionLevel,
        autoBackupEnabled: json['autoBackupEnabled'] as bool? ?? false,
      );

  AppSettingsModel copyWith({
    int? brightnessModeIndex,
    int? colorThemeIndex,
    double? fontSize,
    double? cornerRadius,
    double? animationSpeed,
    bool? compactMode,
    bool? gridView,
    bool? notificationsEnabled,
    bool? vibrationEnabled,
    int? snoozeMinutes,
    bool? voiceEnabled,
    String? voiceGender,
    double? voiceRate,
    double? voicePitch,
    double? voiceVolume,
    bool? aiAutoSchedule,
    bool? aiAutoPrioritize,
    bool? aiSmartNotifications,
    String? aiPersonality,
    String? aiSuggestionLevel,
    bool? autoBackupEnabled,
  }) =>
      AppSettingsModel(
        brightnessModeIndex: brightnessModeIndex ?? this.brightnessModeIndex,
        colorThemeIndex: colorThemeIndex ?? this.colorThemeIndex,
        fontSize: fontSize ?? this.fontSize,
        cornerRadius: cornerRadius ?? this.cornerRadius,
        animationSpeed: animationSpeed ?? this.animationSpeed,
        compactMode: compactMode ?? this.compactMode,
        gridView: gridView ?? this.gridView,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
        snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
        voiceEnabled: voiceEnabled ?? this.voiceEnabled,
        voiceGender: voiceGender ?? this.voiceGender,
        voiceRate: voiceRate ?? this.voiceRate,
        voicePitch: voicePitch ?? this.voicePitch,
        voiceVolume: voiceVolume ?? this.voiceVolume,
        aiAutoSchedule: aiAutoSchedule ?? this.aiAutoSchedule,
        aiAutoPrioritize: aiAutoPrioritize ?? this.aiAutoPrioritize,
        aiSmartNotifications: aiSmartNotifications ?? this.aiSmartNotifications,
        aiPersonality: aiPersonality ?? this.aiPersonality,
        aiSuggestionLevel: aiSuggestionLevel ?? this.aiSuggestionLevel,
        autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      );

  static const AppSettingsModel defaults = AppSettingsModel();
}
