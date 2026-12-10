import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../core/constants/hive_keys.dart';
import '../models/task_model.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  Box get _settingsBox => Hive.box('settings');

  static const String _lastBackupKey = 'lastBackupTime';
  static const String _lastBackupSizeKey = 'lastBackupSize';
  static const String _autoBackupKey = 'autoBackupEnabled';

  bool get autoBackupEnabled =>
      _settingsBox.get(_autoBackupKey, defaultValue: false);

  String get lastBackupTime {
    final raw = _settingsBox.get(_lastBackupKey);
    if (raw == null) return 'Never';
    try {
      final dt = DateTime.parse(raw);
      return DateFormat('MMM dd, yyyy — hh:mm a').format(dt);
    } catch (_) {
      return 'Unknown';
    }
  }

  String get lastBackupSize {
    final bytes = _settingsBox.get(_lastBackupSizeKey, defaultValue: 0) as int;
    if (bytes == 0) return 'N/A';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> setAutoBackup(bool value) async {
    await _settingsBox.put(_autoBackupKey, value);
  }

  // ── Check if auto-backup is due (every 24 hours) ─────────────────────
  Future<void> runAutoBackupIfDue() async {
    if (!autoBackupEnabled) return;
    final raw = _settingsBox.get(_lastBackupKey);
    if (raw != null) {
      try {
        final last = DateTime.parse(raw);
        if (DateTime.now().difference(last).inHours < 24) return;
      } catch (_) {}
    }
    await backupData();
    debugPrint('[BackupService] Auto-backup completed.');
  }

  // ── Collect all data into a single map ───────────────────────────────
  Future<Box<Task>> _resolveTaskBox() async {
    final userEmail = _settingsBox.get(HiveKeys.userEmail);
    if (userEmail != null && userEmail.toString().isNotEmpty) {
      final boxName = HiveKeys.userTaskBox(userEmail.toString());
      if (Hive.isBoxOpen(boxName)) return Hive.box<Task>(boxName);
      return Hive.openBox<Task>(boxName);
    }
    if (Hive.isBoxOpen(HiveKeys.tasksBox)) return Hive.box<Task>(HiveKeys.tasksBox);
    return Hive.openBox<Task>(HiveKeys.tasksBox);
  }

  Future<Map<String, dynamic>> _collectAllData() async {
    final settingsBox = Hive.box(HiveKeys.settingsBox);
    final Map<String, dynamic> settingsData = {};
    for (final key in settingsBox.keys) {
      try {
        final value = settingsBox.get(key);
        // Only serialize JSON-safe primitives
        if (value is String || value is int || value is double || value is bool || value is List || value is Map) {
          settingsData[key.toString()] = value;
        }
      } catch (_) {}
    }

    final List<Map<String, dynamic>> allTasks = [];
    try {
      final taskBox = await _resolveTaskBox();
      for (final task in taskBox.values) {
        allTasks.add(task.toJson());
      }
    } catch (e) {
      debugPrint('[BackupService] Failed reading tasks for backup: $e');
    }

    return {
      'version': '2.0',
      'backupDate': DateTime.now().toIso8601String(),
      'settings': settingsData,
      'tasks': allTasks,
      'taskCount': allTasks.length,
    };
  }

  // ── Backup to JSON file ───────────────────────────────────────────────
  Future<String?> backupData() async {
    try {
      final data = await _collectAllData();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      final bytes = utf8.encode(jsonStr);

      final dir = await _getBackupDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/stm_backup_$timestamp.json');
      await file.writeAsString(jsonStr);

      await _settingsBox.put(_lastBackupKey, DateTime.now().toIso8601String());
      await _settingsBox.put(_lastBackupSizeKey, bytes.length);

      debugPrint('[BackupService] Backup saved to: ${file.path}');
      return file.path;
    } catch (e) {
      debugPrint('[BackupService] Backup error: $e');
      return null;
    }
  }

  // ── Restore from JSON file ────────────────────────────────────────────
  Future<bool> restoreData(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;

      final jsonStr = await file.readAsString();
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      // Restore settings
      final settings = data['settings'] as Map<String, dynamic>?;
      if (settings != null) {
        final settingsBox = Hive.box(HiveKeys.settingsBox);
        for (final entry in settings.entries) {
          // Skip auth state — user must re-login after restore
          if (entry.key == HiveKeys.isAuthenticated) continue;
          await settingsBox.put(entry.key, entry.value);
        }
      }

      // Restore tasks if present in backup
      final tasks = data['tasks'] as List<dynamic>?;
      if (tasks != null) {
        final taskBox = await _resolveTaskBox();
        await taskBox.clear();
        for (final raw in tasks) {
          if (raw is Map) {
            final task = Task.fromJson(Map<String, dynamic>.from(raw));
            if (task.id.isNotEmpty) {
              await taskBox.put(task.id, task);
            }
          }
        }
      }

      debugPrint('[BackupService] Restore completed from: $filePath');
      return true;
    } catch (e) {
      debugPrint('[BackupService] Restore error: $e');
      return false;
    }
  }

  // ── List available backup files ───────────────────────────────────────
  Future<List<FileSystemEntity>> listBackups() async {
    try {
      final dir = await _getBackupDirectory();
      final files = dir
          .listSync()
          .where((f) => f.path.endsWith('.json') && f.path.contains('stm_backup'))
          .toList();
      files.sort((a, b) => b.path.compareTo(a.path)); // newest first
      return files;
    } catch (_) {
      return [];
    }
  }

  // ── Export tasks to CSV ───────────────────────────────────────────────
  Future<String?> exportTasksAsCsv(List<Map<String, dynamic>> tasks) async {
    try {
      final buffer = StringBuffer();
      const columns = [
        'ID',
        'Title',
        'Description',
        'DueDate',
        'Priority',
        'Category',
        'IsCompleted',
        'CreatedAt',
        'Notes',
        'ReminderType',
        'HasReminder',
      ];
      // A UTF-8 BOM helps spreadsheet apps (especially Excel) recognize the
      // encoding, and CRLF is the line ending expected by most CSV readers.
      buffer.write('\uFEFF');
      buffer.write(columns.join(','));
      buffer.write('\r\n');
      for (final task in tasks) {
        // Keep the output order aligned with the header and quote every value
        // so commas, quotes, and line breaks in any field remain valid CSV.
        final row = [
          task['id'],
          task['title'],
          task['description'],
          task['dueDate'],
          task['priority'],
          task['category'],
          task['isCompleted'],
          task['createdAt'],
          task['notes'],
          task['reminderType'],
          task['hasReminder'],
        ].map(_escapeCsvValue).join(',');
        buffer.write(row);
        buffer.write('\r\n');
      }

      final dir = await _getBackupDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/stm_tasks_$timestamp.csv');
      await file.writeAsString(buffer.toString(), encoding: utf8, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('[BackupService] CSV export error: $e');
      return null;
    }
  }

  String _escapeCsvValue(dynamic value) {
    final text = value?.toString() ?? '';
    return '"${text.replaceAll('"', '""')}"';
  }

  // ── Helpers ───────────────────────────────────────────────────────────
  Future<Directory> _getBackupDirectory() async {
    Directory baseDir;
    try {
      if (Platform.isAndroid) {
        // Try external storage first, fall back to app docs
        final dirs = await getExternalStorageDirectories();
        baseDir = dirs?.first ?? await getApplicationDocumentsDirectory();
      } else {
        baseDir = await getApplicationDocumentsDirectory();
      }
    } catch (_) {
      baseDir = await getApplicationDocumentsDirectory();
    }
    final backupDir = Directory('${baseDir.path}/STM_Backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  Future<String> getBackupDirectoryPath() async {
    final dir = await _getBackupDirectory();
    return dir.path;
  }
}
