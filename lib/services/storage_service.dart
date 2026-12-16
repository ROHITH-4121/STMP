import 'package:hive_flutter/hive_flutter.dart';
import '../core/constants/hive_keys.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/logger.dart';

/// Centralised wrapper around Hive.
///
/// All Hive box access in the app should go through this service,
/// not through direct [Hive.box()] calls in providers or screens.
/// This makes it easy to swap Hive for a different local store or
/// a remote store in the future.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  static const String _tag = 'StorageService';

  static const Set<String> _sessionKeys = {
    HiveKeys.isAuthenticated,
    HiveKeys.userName,
    HiveKeys.userEmail,
    HiveKeys.profilePicturePath,
    HiveKeys.firstTime,
    HiveKeys.legacyTasksMigrated,
    'jwt_access_token',
    'jwt_refresh_token',
  };

  // ── Settings box ──────────────────────────────────────────────────────

  Box get _settingsBox => Hive.box(HiveKeys.settingsBox);

  String? get currentUserEmail {
    final email = _settingsBox.get(HiveKeys.userEmail)?.toString().trim();
    return email == null || email.isEmpty ? null : email.toLowerCase();
  }

  String _userPrefix(String email) =>
      'userData_${email.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}_';

  String _storageKey(String key, {String? forUser}) {
    if (_sessionKeys.contains(key)) return key;
    final email = (forUser ?? currentUserEmail)?.trim().toLowerCase();
    if (email == null || email.isEmpty) return key;
    return '${_userPrefix(email)}$key';
  }

  /// Read a value from the settings box.
  T? read<T>(String key, {String? forUser}) {
    try {
      return _settingsBox.get(_storageKey(key, forUser: forUser)) as T?;
    } catch (e) {
      AppLogger.warning('Read failed for key "$key": $e', tag: _tag);
      return null;
    }
  }

  /// Read a value from the settings box, returning [defaultValue] if absent.
  T readOrDefault<T>(String key, T defaultValue, {String? forUser}) {
    try {
      final value = _settingsBox.get(
        _storageKey(key, forUser: forUser),
        defaultValue: defaultValue,
      );
      if (value is T) return value;
      // Handle num type coercions (e.g., int stored as double)
      if (defaultValue is double && value is num) return value.toDouble() as T;
      if (defaultValue is int && value is num) return value.toInt() as T;
      return defaultValue;
    } catch (e) {
      AppLogger.warning('ReadOrDefault failed for key "$key": $e', tag: _tag);
      return defaultValue;
    }
  }

  /// Write a value to the settings box.
  Future<void> write(String key, dynamic value, {String? forUser}) async {
    try {
      await _settingsBox.put(_storageKey(key, forUser: forUser), value);
    } catch (e, st) {
      AppLogger.error('Write failed for key "$key": $e',
          tag: _tag, stackTrace: st);
      throw StorageException('Failed to save setting "$key"', cause: e);
    }
  }

  /// Delete a key from the settings box.
  Future<void> delete(String key, {String? forUser}) async {
    try {
      await _settingsBox.delete(_storageKey(key, forUser: forUser));
    } catch (e) {
      AppLogger.warning('Delete failed for key "$key": $e', tag: _tag);
    }
  }

  /// Write multiple key-value pairs atomically.
  Future<void> writeAll(Map<String, dynamic> entries) async {
    try {
      final email = entries[HiveKeys.userEmail]?.toString() ?? currentUserEmail;
      final scopedEntries = <String, dynamic>{};
      for (final entry in entries.entries) {
        scopedEntries[_storageKey(entry.key, forUser: email)] = entry.value;
      }
      await _settingsBox.putAll(scopedEntries);
    } catch (e, st) {
      AppLogger.error('WriteAll failed: $e', tag: _tag, stackTrace: st);
      throw StorageException('Failed to save settings batch', cause: e);
    }
  }

  /// Returns all keys currently in the settings box.
  Iterable<dynamic> get allKeys => _settingsBox.keys;

  /// Returns all values from the settings box as a [Map].
  Map<String, dynamic> readAll() {
    final result = <String, dynamic>{};
    final email = currentUserEmail;
    final prefix = email == null ? null : _userPrefix(email);
    for (final key in _settingsBox.keys) {
      try {
        final rawKey = key.toString();
        String outputKey;
        if (prefix != null && rawKey.startsWith(prefix)) {
          outputKey = rawKey.substring(prefix.length);
        } else {
          continue;
        }
        if (outputKey == 'legacySettingsMigrated') continue;
        final value = _settingsBox.get(key);
        if (value is String ||
            value is int ||
            value is double ||
            value is bool ||
            value is List ||
            value is Map) {
          result[outputKey] = value;
        }
      } catch (_) {}
    }
    return result;
  }

  /// Clears all data in the settings box.
  Future<void> clearAll() async {
    try {
      await _settingsBox.clear();
    } catch (e) {
      throw StorageException('Failed to clear settings', cause: e);
    }
  }

  /// Moves old unscoped preferences to the previously signed-in account once.
  Future<void> migrateLegacySettingsForCurrentUser() async {
    final email = currentUserEmail;
    if (email == null) return;
    final prefix = _userPrefix(email);
    final marker = '${prefix}legacySettingsMigrated';
    if (_settingsBox.get(marker, defaultValue: false) == true) return;

    for (final rawKey in _settingsBox.keys.toList()) {
      final key = rawKey.toString();
      if (_sessionKeys.contains(key) || key.startsWith('userData_')) continue;
      const perAccountKeys = [
        'userName_',
        'profilePicturePath_',
        'sampleTasksAdded_',
      ];
      if (perAccountKeys.any(key.startsWith) && !key.endsWith('_$email')) {
        continue;
      }
      final scopedKey = '$prefix$key';
      if (!_settingsBox.containsKey(scopedKey)) {
        await _settingsBox.put(scopedKey, _settingsBox.get(rawKey));
      }
      await _settingsBox.delete(rawKey);
    }
    await _settingsBox.put(marker, true);
  }

  /// Clears only the active user's local data and current session.
  Future<void> clearCurrentUserData({String? forUser}) async {
    final email = forUser ?? currentUserEmail;
    if (email != null) {
      final prefix = _userPrefix(email);
      final keys = _settingsBox.keys
          .where((key) => key.toString().startsWith(prefix))
          .toList();
      await _settingsBox.deleteAll(keys);
    }
    await clearSession();
  }

  Future<void> clearSession() async {
    await _settingsBox.deleteAll([
      HiveKeys.isAuthenticated,
      HiveKeys.userName,
      HiveKeys.userEmail,
      HiveKeys.profilePicturePath,
      'jwt_access_token',
      'jwt_refresh_token',
    ]);
  }

  // ── Named box helpers ─────────────────────────────────────────────────

  /// Returns true if a Hive box with [boxName] is already open.
  bool isBoxOpen(String boxName) => Hive.isBoxOpen(boxName);

  /// Opens a named Hive box (no-op if already open).
  Future<Box<T>> openBox<T>(String boxName) async {
    if (Hive.isBoxOpen(boxName)) return Hive.box<T>(boxName);
    return Hive.openBox<T>(boxName);
  }

  /// Returns an already-open named box.
  Box<T> box<T>(String boxName) => Hive.box<T>(boxName);
}
