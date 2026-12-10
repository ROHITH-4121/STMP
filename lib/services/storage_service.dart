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

  // ── Settings box ──────────────────────────────────────────────────────

  Box get _settingsBox => Hive.box(HiveKeys.settingsBox);

  /// Read a value from the settings box.
  T? read<T>(String key) {
    try {
      return _settingsBox.get(key) as T?;
    } catch (e) {
      AppLogger.warning('Read failed for key "$key": $e', tag: _tag);
      return null;
    }
  }

  /// Read a value from the settings box, returning [defaultValue] if absent.
  T readOrDefault<T>(String key, T defaultValue) {
    try {
      final value = _settingsBox.get(key, defaultValue: defaultValue);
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
  Future<void> write(String key, dynamic value) async {
    try {
      await _settingsBox.put(key, value);
    } catch (e, st) {
      AppLogger.error('Write failed for key "$key": $e', tag: _tag, stackTrace: st);
      throw StorageException('Failed to save setting "$key"', cause: e);
    }
  }

  /// Delete a key from the settings box.
  Future<void> delete(String key) async {
    try {
      await _settingsBox.delete(key);
    } catch (e) {
      AppLogger.warning('Delete failed for key "$key": $e', tag: _tag);
    }
  }

  /// Write multiple key-value pairs atomically.
  Future<void> writeAll(Map<String, dynamic> entries) async {
    try {
      await _settingsBox.putAll(entries);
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
    for (final key in _settingsBox.keys) {
      try {
        final value = _settingsBox.get(key);
        if (value is String || value is int || value is double || value is bool || value is List || value is Map) {
          result[key.toString()] = value;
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
