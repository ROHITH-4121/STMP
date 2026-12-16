import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';

/// Supported color accent themes
enum AppColorTheme {
  blue,
  purple,
  green,
  orange,
  red,
  pink,
  teal,
  black,
  midnight,
  gradient,
}

/// Brightness mode
enum AppBrightnessMode { light, dark, system }

class ThemeProvider extends ChangeNotifier {
  final SettingsService _settingsService = SettingsService();

  // ── State ─────────────────────────────────────────────────────────────
  AppBrightnessMode _brightnessMode = AppBrightnessMode.dark;
  AppColorTheme _colorTheme = AppColorTheme.blue;
  bool _isLoaded = false;
  String? _activeUserEmail;

  // Dashboard customization
  double _fontSize = 1.0;
  double _cornerRadius = 16.0;
  double _animationSpeed = 1.0;
  bool _compactMode = false;
  bool _gridView = false;

  // ── Getters ───────────────────────────────────────────────────────────
  bool get isLoaded => _isLoaded;
  AppBrightnessMode get brightnessMode => _brightnessMode;
  AppColorTheme get colorTheme => _colorTheme;
  double get fontSize => _fontSize;
  double get cornerRadius => _cornerRadius;
  double get animationSpeed => _animationSpeed;
  bool get compactMode => _compactMode;
  bool get gridView => _gridView;

  bool get isDarkMode {
    if (_brightnessMode == AppBrightnessMode.system) {
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      return brightness == Brightness.dark;
    }
    return _brightnessMode == AppBrightnessMode.dark;
  }

  // ── Color palette map ─────────────────────────────────────────────────
  static const Map<AppColorTheme, Color> seedColors = {
    AppColorTheme.blue: Color(0xFF2196F3),
    AppColorTheme.purple: Color(0xFF9C27B0),
    AppColorTheme.green: Color(0xFF4CAF50),
    AppColorTheme.orange: Color(0xFFFF9800),
    AppColorTheme.red: Color(0xFFF44336),
    AppColorTheme.pink: Color(0xFFE91E63),
    AppColorTheme.teal: Color(0xFF009688),
    AppColorTheme.black: Color(0xFF424242),
    AppColorTheme.midnight: Color(0xFF1A237E),
    AppColorTheme.gradient: Color(0xFF6C63FF),
  };

  static const Map<AppColorTheme, String> themeNames = {
    AppColorTheme.blue: 'Ocean Blue',
    AppColorTheme.purple: 'Royal Purple',
    AppColorTheme.green: 'Forest Green',
    AppColorTheme.orange: 'Sunset Orange',
    AppColorTheme.red: 'Crimson Red',
    AppColorTheme.pink: 'Rose Pink',
    AppColorTheme.teal: 'Deep Teal',
    AppColorTheme.black: 'Charcoal',
    AppColorTheme.midnight: 'Midnight Navy',
    AppColorTheme.gradient: 'Cosmic Gradient',
  };

  Color get primaryColor => seedColors[_colorTheme] ?? const Color(0xFF2196F3);

  // ── Constructor ───────────────────────────────────────────────────────
  ThemeProvider() {
    _activeUserEmail = StorageService().currentUserEmail;
    _loadSettings();
  }

  void updateUser(String? email) {
    final normalized = email?.toLowerCase().trim();
    if (_activeUserEmail == normalized) return;
    _activeUserEmail = normalized;
    _isLoaded = false;
    notifyListeners();
    _loadSettings();
  }

  // ── Persistence ───────────────────────────────────────────────────────
  void _loadSettings() {
    try {
      final brightness = _settingsService.brightnessModeIndex;
      _brightnessMode = AppBrightnessMode.values[brightness.clamp(0, 2)];

      final colorIndex = _settingsService.colorThemeIndex;
      _colorTheme = AppColorTheme
          .values[colorIndex.clamp(0, AppColorTheme.values.length - 1)];

      _fontSize = _settingsService.fontSize;
      _cornerRadius = _settingsService.cornerRadius;
      _animationSpeed = _settingsService.animationSpeed;
      _compactMode = _settingsService.compactMode;
      _gridView = _settingsService.gridView;
    } catch (_) {
      // Use defaults on any error
    }
    _isLoaded = true;
    notifyListeners();
  }

  // ── Setters ───────────────────────────────────────────────────────────
  void setBrightnessMode(AppBrightnessMode mode) {
    _brightnessMode = mode;
    _settingsService.setBrightnessModeIndex(mode.index);
    notifyListeners();
  }

  void setColorTheme(AppColorTheme theme) {
    _colorTheme = theme;
    _settingsService.setColorThemeIndex(theme.index);
    notifyListeners();
  }

  // Legacy toggle for backward compat
  void toggleTheme() {
    _brightnessMode =
        isDarkMode ? AppBrightnessMode.light : AppBrightnessMode.dark;
    _settingsService.setBrightnessModeIndex(_brightnessMode.index);
    notifyListeners();
  }

  void setFontSize(double value) {
    _fontSize = value.clamp(0.8, 1.4);
    _settingsService.setFontSize(_fontSize);
    notifyListeners();
  }

  void setCornerRadius(double value) {
    _cornerRadius = value.clamp(0.0, 32.0);
    _settingsService.setCornerRadius(_cornerRadius);
    notifyListeners();
  }

  void setAnimationSpeed(double value) {
    _animationSpeed = value.clamp(0.5, 2.0);
    _settingsService.setAnimationSpeed(_animationSpeed);
    notifyListeners();
  }

  void setCompactMode(bool value) {
    _compactMode = value;
    _settingsService.setCompactMode(value);
    notifyListeners();
  }

  void setGridView(bool value) {
    _gridView = value;
    _settingsService.setGridView(value);
    notifyListeners();
  }

  // ── ThemeData builder ─────────────────────────────────────────────────
  ThemeData get themeData {
    final seed = primaryColor;
    final dark = isDarkMode;
    final radius = _cornerRadius;

    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: dark ? Brightness.dark : Brightness.light,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: _scaffoldBg(dark),
      textTheme:
          (dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
              .apply(
        bodyColor: dark ? Colors.white : const Color(0xFF1A1A2E),
        displayColor: dark ? Colors.white : const Color(0xFF1A1A2E),
      ),
      cardTheme: CardThemeData(
        elevation: dark ? 4 : 2,
        color: dark ? const Color(0xFF1E293B) : Colors.white,
        shadowColor: seed.withValues(alpha: 0.15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: dark ? const Color(0xFF0F172A) : scheme.surface,
        foregroundColor: dark ? Colors.white : scheme.onSurface,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: dark ? Colors.white : const Color(0xFF1A1A2E),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF0F172A) : scheme.surface,
        indicatorColor: seed.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius * 0.75),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius * 0.75),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius * 0.75),
          borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius * 0.75),
          borderSide: BorderSide(color: seed, width: 2),
        ),
        filled: true,
        fillColor: dark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.03),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return seed;
          return null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected))
            return seed.withValues(alpha: 0.5);
          return null;
        }),
      ),
      dividerTheme: DividerThemeData(
        color: dark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.08),
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: 20,
          vertical: _compactMode ? 2 : 6,
        ),
        minVerticalPadding: _compactMode ? 4 : 8,
      ),
    );

    return base;
  }

  Color _scaffoldBg(bool dark) {
    if (!dark) return const Color(0xFFF8F9FA);
    switch (_colorTheme) {
      case AppColorTheme.midnight:
        return const Color(0xFF050A1F);
      case AppColorTheme.black:
        return const Color(0xFF0A0A0A);
      default:
        return const Color(0xFF0F172A);
    }
  }
}
