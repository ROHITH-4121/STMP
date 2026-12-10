import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/backup_service.dart';
import '../providers/task_provider.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final BackupService _backup = BackupService();
  bool _isBackingUp = false;
  bool _isRestoring = false;
  List<FileSystemEntity> _backupFiles = [];
  bool _autoBackup = false;

  @override
  void initState() {
    super.initState();
    _autoBackup = _backup.autoBackupEnabled;
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final files = await _backup.listBackups();
    if (mounted) setState(() => _backupFiles = files);
  }

  Future<void> _performBackup() async {
    setState(() => _isBackingUp = true);
    final path = await _backup.backupData();
    if (mounted) {
      setState(() => _isBackingUp = false);
      if (path != null) {
        await _loadBackups();
        _showSnackBar('✅ Backup saved to:\n$path', Colors.green);
      } else {
        _showSnackBar('❌ Backup failed. Please try again.', Colors.red);
      }
    }
  }

  Future<void> _performExportCsv() async {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final tasks = taskProvider.exportToMapList();
    final path = await _backup.exportTasksAsCsv(tasks);
    if (mounted) {
      if (path != null) {
        _showSnackBar('✅ Tasks exported to:\n$path', Colors.green);
      } else {
        _showSnackBar('❌ Export failed.', Colors.red);
      }
    }
  }

  Future<void> _restoreFromFile(String path) async {
    final confirmed = await _showConfirmDialog(
      'Restore Backup',
      'This will restore your backed-up settings and tasks. Continue?',
    );
    if (!confirmed) return;

    setState(() => _isRestoring = true);
    final success = await _backup.restoreData(path);
    if (mounted) {
      if (success) {
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);
        await taskProvider.syncTaskReminders();
        taskProvider.refresh();
      }
      setState(() => _isRestoring = false);
      if (success) {
        _showSnackBar('✅ Data restored successfully!', Colors.green);
      } else {
        _showSnackBar('❌ Restore failed. File may be corrupted.', Colors.red);
      }
    }
  }

  Future<bool> _showConfirmDialog(String title, String content) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(title,
                style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            content: Text(content, style: GoogleFonts.inter()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('CONFIRM'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBackups,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Status Card ──────────────────────────────────────────────
          _buildStatusCard(context, primary),

          const SizedBox(height: 20),

          // ── Backup Actions ───────────────────────────────────────────
          _sectionHeader(context, 'Backup', Icons.backup_outlined),
          const SizedBox(height: 12),

          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                // Auto backup toggle
                SwitchListTile(
                  secondary: Icon(Icons.autorenew, color: primary),
                  title: Text('Auto Backup',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                  subtitle: Text('Automatically backup every 24 hours',
                      style: GoogleFonts.inter(fontSize: 12)),
                  value: _autoBackup,
                  onChanged: (val) async {
                    await _backup.setAutoBackup(val);
                    setState(() => _autoBackup = val);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.save_alt, color: primary, size: 20),
                  ),
                  title: Text('Manual Backup',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                  subtitle: Text('Save all app data to a file',
                      style: GoogleFonts.inter(fontSize: 12)),
                  trailing: _isBackingUp
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: _isBackingUp ? null : _performBackup,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.table_chart_outlined,
                        color: Colors.green, size: 20),
                  ),
                  title: Text('Export Tasks as CSV',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                  subtitle: Text('Export your task list to a spreadsheet file',
                      style: GoogleFonts.inter(fontSize: 12)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: _performExportCsv,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Previous Backups ─────────────────────────────────────────
          _sectionHeader(context, 'Previous Backups', Icons.history_outlined),
          const SizedBox(height: 12),

          if (_backupFiles.isEmpty)
            _buildEmptyState(context)
          else
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: _backupFiles.asMap().entries.map((entry) {
                  final i = entry.key;
                  final file = entry.value;
                  final name = file.path.split(Platform.pathSeparator).last;
                  final stat = file.statSync();
                  final sizeKb = (stat.size / 1024).toStringAsFixed(1);
                  return Column(
                    children: [
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.folder_zip_outlined,
                              color: Colors.blue, size: 20),
                        ),
                        title: Text(name,
                            style: GoogleFonts.inter(
                                fontSize: 12, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis),
                        subtitle: Text('$sizeKb KB',
                            style: GoogleFonts.inter(fontSize: 11)),
                        trailing: TextButton(
                          onPressed: _isRestoring
                              ? null
                              : () => _restoreFromFile(file.path),
                          child: _isRestoring
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text('Restore',
                                  style: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      color: primary)),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),

          const SizedBox(height: 32),

          // ── Backup Now CTA ───────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isBackingUp ? null : _performBackup,
              icon: _isBackingUp
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _isBackingUp ? 'Backing Up…' : 'Backup Now',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, Color primary) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primary.withValues(alpha: 0.8), primary.withValues(alpha: 0.5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user, color: Colors.white, size: 40),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backup Status',
                    style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
                const SizedBox(height: 4),
                Text('Last: ${_backup.lastBackupTime}',
                    style: GoogleFonts.inter(
                        color: Colors.white70, fontSize: 12)),
                Text('Size: ${_backup.lastBackupSize}',
                    style: GoogleFonts.inter(
                        color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.history, size: 48, color: Colors.grey.withValues(alpha: 0.4)),
          const SizedBox(height: 12),
          Text('No backups yet',
              style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 4),
          Text('Tap "Backup Now" to create your first backup.',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, IconData icon) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(icon, size: 18, color: primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
              fontWeight: FontWeight.bold, fontSize: 14, color: primary),
        ),
      ],
    );
  }
}
