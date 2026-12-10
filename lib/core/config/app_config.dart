import 'package:flutter/foundation.dart';

/// Centralized application configuration.
///
/// Replace [apiBaseUrl] with your actual Django backend URL when ready.
/// All API calls should reference this file — never hardcode URLs anywhere.
class AppConfig {
  AppConfig._(); // prevent instantiation

  // ── Environment ───────────────────────────────────────────────────────
  static const String environment = 'development'; // 'development' | 'staging' | 'production'
  static bool get isDevelopment => environment == 'development';
  static bool get isProduction => environment == 'production';

  // ── API ──────────────────────────────────────────────────────────────
  /// Placeholder Django REST API base URL.
  static String get apiBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:8000/api/v1';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }

  /// Connection timeout in milliseconds.
  static const int connectTimeoutMs = 15000;

  /// Receive timeout in milliseconds.
  static const int receiveTimeoutMs = 30000;

  /// Number of retry attempts on network failure.
  static const int maxRetries = 3;

  // ── App Info ──────────────────────────────────────────────────────────
  static const String appName = 'Smart Task Manager Pro';
  static const String appVersion = '2.0.0';
  static const String appBuildNumber = '1';
  static const String supportEmail = 'support@smarttaskpro.app';

  // ── Feature Flags ─────────────────────────────────────────────────────
  /// When true, API calls return mock data instead of hitting the backend.
  static const bool useMockApi = false;

  /// Enable AI scheduling features.
  static const bool enableAiScheduling = true;

  /// Enable voice reminder features.
  static const bool enableVoiceReminders = true;

  /// Enable auto-backup feature.
  static const bool enableAutoBackup = true;

  /// Enable push notification support (Firebase not yet connected).
  static const bool enablePushNotifications = false;
}
