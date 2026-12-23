import 'package:flutter/foundation.dart';

/// Centralized application configuration.
///
/// Replace [apiBaseUrl] with your actual Django backend URL when ready.
/// All API calls should reference this file — never hardcode URLs anywhere.
class AppConfig {
  AppConfig._(); // prevent instantiation

  /// Optional backend URL override for builds that target another host.
  /// Example: --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
  static const String _apiBaseUrlOverride =
      String.fromEnvironment('API_BASE_URL');

  // ── Environment ───────────────────────────────────────────────────────
  static const String environment =
      'development'; // 'development' | 'staging' | 'production'
  static bool get isDevelopment => environment == 'development';
  static bool get isProduction => environment == 'production';

  // ── API ──────────────────────────────────────────────────────────────
  /// Placeholder Django REST API base URL.
  static String get apiBaseUrl {
    if (_apiBaseUrlOverride.trim().isNotEmpty) {
      return _apiBaseUrlOverride.trim().replaceFirst(RegExp(r'/+$'), '');
    }
    if (kIsWeb) {
      return webApiBaseUrlForHost(Uri.base.host);
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Physical Android devices must use the computer's LAN address; their
      // 127.0.0.1 is the phone itself. Update this address when the PC's IP
      // changes, or supply API_BASE_URL when building.
      return 'http://10.87.19.99:8000/api/v1';
    }
    return 'http://localhost:8000/api/v1';
  }

  /// Resolves Django on the same machine/network as the page during local
  /// development. A localhost page must call localhost:8000, while a page
  /// opened from the computer's LAN address should use that same LAN address.
  /// Hosted deployments must pass API_BASE_URL because private LAN addresses
  /// cannot be reached by public visitors.
  static String webApiBaseUrlForHost(String pageHost) {
    final host = pageHost.trim().toLowerCase();
    if (host == 'localhost' ||
        host == '::1' ||
        host.endsWith('.local') ||
        _isPrivateIpv4(host)) {
      final formattedHost = host.contains(':') ? '[$host]' : host;
      return 'http://$formattedHost:8000/api/v1';
    }
    // Keep the configured development LAN fallback for older local builds.
    return 'http://10.87.19.99:8000/api/v1';
  }

  static bool _isPrivateIpv4(String host) {
    final match = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
        .firstMatch(host);
    if (match == null) return false;
    final octets = List<int>.generate(
      4,
      (index) => int.parse(match.group(index + 1)!),
    );
    if (octets.any((octet) => octet < 0 || octet > 255)) return false;
    return octets[0] == 10 ||
        (octets[0] == 172 && octets[1] >= 16 && octets[1] <= 31) ||
        (octets[0] == 192 && octets[1] == 168) ||
        octets[0] == 127;
  }

  /// Connection timeout in milliseconds.
  static const int connectTimeoutMs = 15000;

  /// Receive timeout in milliseconds.
  static const int receiveTimeoutMs = 30000;

  /// Number of retry attempts on network failure.
  static const int maxRetries = 3;

  // ── App Info ──────────────────────────────────────────────────────────
  static const String appName = 'Smart Task Manager Pro';
  static const String appVersion = '2.0.1';
  static const String appBuildNumber = '2';
  static const String supportEmail = 'support@smarttaskpro.app';

  /// Google OAuth Web client ID used as the backend token audience.
  static const String googleServerClientId =
      '902386080252-c4tiu2panmu257uldar4aks598m636ad.apps.googleusercontent.com';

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
