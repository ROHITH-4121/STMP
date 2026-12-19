import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/theme_provider.dart';
import '../providers/task_provider.dart';
import '../providers/auth_provider.dart';
import '../services/voice_service.dart';
import '../services/notification_service.dart';
import '../services/backup_service.dart';
import '../services/storage_service.dart';
import '../providers/planner_provider.dart';
import 'login_screen.dart';
import 'theme_settings_screen.dart';
import 'voice_settings_screen.dart';
import 'backup_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();

  bool get _notificationsEnabled =>
      _storage.readOrDefault('notificationsEnabled', true);
  bool get _vibrationEnabled =>
      _storage.readOrDefault('vibrationEnabled', true);
  int get _snoozeMinutes => _storage.readOrDefault('snoozeMinutes', 10);
  bool get _autoSchedule => _storage.readOrDefault('ai_autoSchedule', true);
  bool get _autoPrioritize => _storage.readOrDefault('ai_autoPrioritize', true);
  bool get _smartNotifications =>
      _storage.readOrDefault('ai_smartNotifications', true);
  String get _aiPersonality =>
      _storage.readOrDefault('ai_personality', 'Balanced');
  String get _aiSuggestionLevel =>
      _storage.readOrDefault('ai_suggestionLevel', 'Medium');

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // ─────────────────────────────────────────────────────────────
          // ACCOUNT
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'Account', Icons.account_circle_outlined),

          // Profile tile
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              ListTile(
                leading: _buildAvatar(authProvider, primary),
                title: Text(authProvider.userName ?? 'User',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(authProvider.userEmail ?? '',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
                trailing: OutlinedButton(
                  onPressed: () => _showEditNameDialog(context, authProvider),
                  style: OutlinedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: Text('Edit', style: TextStyle(fontSize: 13)),
                ),
              ),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.photo_camera_outlined,
                  label: 'Change Profile Picture',
                  onTap: () => _pickProfilePicture(context, authProvider)),
              _buildTile(context,
                  icon: Icons.lock_outline,
                  label: 'Change Password',
                  onTap: () => _showChangePasswordDialog(context)),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.logout,
                  label: 'Logout',
                  iconColor: Colors.red,
                  onTap: () => _confirmLogout(context, authProvider)),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // APP SETTINGS
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'App Settings', Icons.settings_outlined),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              _buildDropdownTile(
                context,
                icon: Icons.language,
                label: 'Language',
                value: authProvider.language,
                items: [
                  'English',
                  'Spanish',
                  'French',
                  'German',
                  'Hindi',
                  'Arabic'
                ],
                onChanged: (val) => authProvider.updateProfile(language: val),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.access_time,
                label: 'Time Format',
                value: authProvider.timeFormat,
                items: ['12', '24'],
                displayItems: ['12-Hour (AM/PM)', '24-Hour'],
                onChanged: (val) => authProvider.updateProfile(timeFormat: val),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.calendar_today,
                label: 'Date Format',
                value: authProvider.dateFormat,
                items: ['MM/dd/yyyy', 'dd/MM/yyyy', 'yyyy-MM-dd'],
                onChanged: (val) => authProvider.updateProfile(dateFormat: val),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.view_week_outlined,
                label: 'Week Starts On',
                value: authProvider.weekStartsOn,
                items: ['Monday', 'Sunday', 'Saturday'],
                onChanged: (val) =>
                    authProvider.updateProfile(weekStartsOn: val),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.public,
                label: 'Time Zone',
                value: authProvider.timezone,
                items: [
                  'Asia/Kolkata',
                  'America/New_York',
                  'America/Los_Angeles',
                  'Europe/London',
                  'Europe/Paris',
                  'Asia/Tokyo',
                  'Asia/Dubai',
                  'Australia/Sydney',
                ],
                onChanged: (val) => authProvider.updateProfile(timezone: val),
              ),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // APPEARANCE
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'Appearance', Icons.palette_outlined),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              _buildTile(context,
                  icon: Icons.color_lens_outlined,
                  label: 'Theme & Colors',
                  subtitle: ThemeProvider.themeNames[themeProvider.colorTheme],
                  trailing: _colorDot(themeProvider.primaryColor),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ThemeSettingsScreen()))),
              const Divider(height: 1),
              SwitchListTile(
                secondary: Icon(
                    themeProvider.isDarkMode
                        ? Icons.dark_mode
                        : Icons.light_mode,
                    color: primary),
                title: Text('Dark Mode',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                subtitle: Text('Toggle light/dark theme',
                    style: TextStyle(fontSize: 12)),
                value: themeProvider.isDarkMode,
                onChanged: (_) => themeProvider.toggleTheme(),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              ),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // NOTIFICATIONS
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(
              context, 'Notifications', Icons.notifications_outlined),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              _buildSwitchTile(
                context,
                icon: Icons.notifications_active_outlined,
                label: 'Enable Notifications',
                subtitle: kIsWeb
                    ? 'Browser alerts while this tab is open'
                    : 'Local reminders 15 minutes before and at the due time',
                value: _notificationsEnabled,
                onChanged: _setNotificationsEnabled,
              ),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.record_voice_over_outlined,
                  label: 'Voice Notifications',
                  subtitle: VoiceService().isEnabled ? 'Enabled' : 'Disabled',
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: VoiceService().isEnabled
                          ? Colors.green.withValues(alpha: 0.15)
                          : Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      VoiceService().isEnabled ? 'ON' : 'OFF',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: VoiceService().isEnabled
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const VoiceSettingsScreen()))),
              const Divider(height: 1),
              _buildSwitchTile(
                context,
                icon: Icons.vibration,
                label: 'Vibration',
                subtitle: 'Vibrate on notifications',
                value: _vibrationEnabled,
                onChanged: (val) =>
                    setState(() => _storage.write('vibrationEnabled', val)),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.snooze,
                label: 'Snooze Duration',
                value: _snoozeMinutes.toString(),
                items: ['5', '10', '15', '30'],
                displayItems: [
                  '5 minutes',
                  '10 minutes',
                  '15 minutes',
                  '30 minutes'
                ],
                onChanged: (val) => setState(
                    () => _storage.write('snoozeMinutes', int.parse(val!))),
              ),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // AI SETTINGS
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'AI Settings', Icons.smart_toy_outlined),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              _buildDropdownTile(
                context,
                icon: Icons.psychology_outlined,
                label: 'AI Personality',
                value: _aiPersonality,
                items: ['Motivating', 'Balanced', 'Strict', 'Relaxed', 'Coach'],
                onChanged: (val) =>
                    setState(() => _storage.write('ai_personality', val)),
              ),
              const Divider(height: 1),
              _buildDropdownTile(
                context,
                icon: Icons.tips_and_updates_outlined,
                label: 'Suggestion Level',
                value: _aiSuggestionLevel,
                items: ['Low', 'Medium', 'High', 'Maximum'],
                onChanged: (val) =>
                    setState(() => _storage.write('ai_suggestionLevel', val)),
              ),
              const Divider(height: 1),
              _buildSwitchTile(
                context,
                icon: Icons.calendar_month_outlined,
                label: 'Auto Schedule',
                subtitle: 'AI automatically plans your day',
                value: _autoSchedule,
                onChanged: (val) =>
                    setState(() => _storage.write('ai_autoSchedule', val)),
              ),
              const Divider(height: 1),
              _buildSwitchTile(
                context,
                icon: Icons.low_priority,
                label: 'Auto Prioritize Tasks',
                subtitle: 'AI assigns priority based on context',
                value: _autoPrioritize,
                onChanged: (val) =>
                    setState(() => _storage.write('ai_autoPrioritize', val)),
              ),
              const Divider(height: 1),
              _buildSwitchTile(
                context,
                icon: Icons.notifications_active_outlined,
                label: 'Smart Notifications',
                subtitle: 'Deliver notifications at optimal times',
                value: _smartNotifications,
                onChanged: (val) async {
                  await _storage.write('ai_smartNotifications', val);
                  if (!context.mounted) return;
                  setState(() {});
                  context.read<PlannerProvider>().refreshNotifications();
                },
              ),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // PRIVACY & DATA
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'Privacy & Data', Icons.security_outlined),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              _buildTile(context,
                  icon: Icons.backup_outlined,
                  label: 'Backup & Restore',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const BackupScreen()))),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.file_upload_outlined,
                  label: 'Export Tasks',
                  subtitle: 'Save tasks as CSV file', onTap: () async {
                final tp = Provider.of<TaskProvider>(context, listen: false);
                final path = await BackupService()
                    .exportTasksAsCsv(tp.exportToMapList());
                if (context.mounted && path != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(kIsWeb
                          ? 'CSV downloaded: $path'
                          : 'Exported to: $path'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('CSV export failed. Please try again.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.delete_sweep_outlined,
                  label: 'Clear Completed Tasks',
                  iconColor: Colors.orange,
                  onTap: () => _confirmAction(context, 'Clear Completed Tasks?',
                          'This will permanently delete all completed tasks.',
                          () {
                        for (var task in taskProvider.completedTasks) {
                          taskProvider.deleteTask(task);
                        }
                      })),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.cached,
                  label: 'Clear Cache',
                  subtitle: 'Clear cached images',
                  iconColor: Colors.orange, onTap: () {
                PaintingBinding.instance.imageCache.clear();
                PaintingBinding.instance.imageCache.clearLiveImages();
                _showSnackbar(context, '✅ Cached images cleared.');
              }),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.restore_outlined,
                  label: 'Reset App Data',
                  iconColor: Colors.red,
                  onTap: () => _confirmAction(context, 'Reset All Data?',
                          'This will delete all tasks and settings. Cannot be undone.',
                          () async {
                        final accountEmail = authProvider.userEmail;
                        await taskProvider.clearAllTasks();
                        await authProvider.logout();
                        await _storage.clearCurrentUserData(
                            forUser: accountEmail);
                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const LoginScreen()),
                              (_) => false);
                        }
                      })),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.person_off_outlined,
                  label: 'Delete Account',
                  iconColor: Colors.red,
                  onTap: () => _confirmAction(context, 'Delete Account?',
                          'Your account will be permanently deleted.',
                          () async {
                        await authProvider.deleteAccount();
                        if (context.mounted) {
                          Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const LoginScreen()),
                              (_) => false);
                        }
                      })),
            ]),
          ),

          // ─────────────────────────────────────────────────────────────
          // ABOUT
          // ─────────────────────────────────────────────────────────────
          _sectionHeader(context, 'About', Icons.info_outline),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              const ListTile(
                leading: Icon(Icons.verified_outlined, color: Colors.green),
                title: Text('Version'),
                trailing: Text('2.0.0',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              ),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.article_outlined,
                  label: 'Terms & Conditions',
                  onTap: () => _showInfoDialog(context, 'Terms & Conditions',
                      'By using Smart Task Manager Pro, you agree to use the app responsibly. All data is stored locally on your device.')),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () => _showInfoDialog(context, 'Privacy Policy',
                      'We do not collect or share any personal data. All information remains on your device. We use local storage (Hive) for persistence.')),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.support_agent_outlined,
                  label: 'Contact Support',
                  onTap: () => _showInfoDialog(context, 'Contact Support',
                      'For support, reach out to us at support@smarttaskpro.app')),
              const Divider(height: 1),
              _buildTile(context,
                  icon: Icons.star_outline,
                  label: 'Rate App',
                  onTap: () =>
                      _showSnackbar(context, '⭐ Thanks for your feedback!')),
            ]),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _setNotificationsEnabled(bool enabled) async {
    final taskProvider = context.read<TaskProvider>();
    final plannerProvider = context.read<PlannerProvider>();
    final granted =
        await NotificationService().setNotificationsEnabled(enabled);
    if (!mounted) return;

    if (granted && enabled) {
      await taskProvider.syncTaskReminders();
      plannerProvider.refreshNotifications();
    }
    if (!mounted) return;
    setState(() {});
    if (enabled && !granted) {
      _showSnackbar(context, 'Notification permission was not granted.');
    }
  }

  // ── Widget builders ───────────────────────────────────────────────────

  Widget _sectionHeader(BuildContext context, String title, IconData icon) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: primary),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    Widget? trailing,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? primary).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: iconColor ?? primary),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
      subtitle: subtitle != null
          ? Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey))
          : null,
      trailing: trailing ?? const Icon(Icons.arrow_forward_ios, size: 13),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return SwitchListTile(
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: primary),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
      subtitle:
          Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey)),
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
    );
  }

  Widget _buildDropdownTile<T>(
    BuildContext context, {
    required IconData icon,
    required String label,
    required T value,
    required List<T> items,
    List<String>? displayItems,
    required ValueChanged<T?> onChanged,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: primary),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
      trailing: DropdownButton<T>(
        value: items.contains(value) ? value : null,
        underline: const SizedBox(),
        isDense: true,
        items: items.asMap().entries.map((e) {
          final displayText =
              displayItems != null && e.key < displayItems.length
                  ? displayItems[e.key]
                  : e.value.toString();
          return DropdownMenuItem<T>(
            value: e.value,
            child: Text(displayText, style: TextStyle(fontSize: 13)),
          );
        }).toList(),
        onChanged: onChanged,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }

  Widget _buildAvatar(AuthProvider auth, Color primary) {
    final path = auth.profilePicturePath;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http')) {
        return CircleAvatar(
          radius: 22,
          backgroundImage: NetworkImage(path),
          onBackgroundImageError: (_, __) {},
        );
      }
      if (!kIsWeb && File(path).existsSync()) {
        return CircleAvatar(
          radius: 22,
          backgroundImage: FileImage(File(path)),
          onBackgroundImageError: (_, __) {},
        );
      }
    }
    return CircleAvatar(
      radius: 22,
      backgroundColor: primary,
      child: Text(
        auth.initials,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }

  Widget _colorDot(Color color) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  // ── Dialogs & Actions ─────────────────────────────────────────────────

  Future<void> _showEditNameDialog(
      BuildContext context, AuthProvider auth) async {
    final controller = TextEditingController(text: auth.userName);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit Name', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Your Name',
            prefixIcon: Icon(Icons.person_outline),
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await auth.updateProfile(name: controller.text.trim());
      if (context.mounted) {
        _showSnackbar(context, '✅ Name updated!');
      }
    }
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Change Password',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (errorMsg != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      errorMsg!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                TextFormField(
                  controller: oldPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Current Password',
                      prefixIcon: Icon(Icons.lock_open_outlined)),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Enter current password'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'New Password',
                      prefixIcon: Icon(Icons.lock_outline)),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      prefixIcon: Icon(Icons.lock_reset_outlined)),
                  validator: (v) =>
                      v != newPassCtrl.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        isSubmitting = true;
                        errorMsg = null;
                      });
                      try {
                        final auth =
                            Provider.of<AuthProvider>(context, listen: false);
                        await auth.changePassword(
                          oldPassword: oldPassCtrl.text,
                          newPassword: newPassCtrl.text,
                          newPasswordConfirm: confirmPassCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          _showSnackbar(
                              context, '✅ Password updated successfully!');
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                          errorMsg = e.toString().replaceFirst(
                              RegExp(
                                  r'^ApiException\[[^\]]+\]\s*(HTTP\s*\d+:\s*)?'),
                              '');
                        });
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update'),
            ),
          ],
        ),
      ),
    );
    oldPassCtrl.dispose();
    newPassCtrl.dispose();
    confirmPassCtrl.dispose();
  }

  Future<void> _pickProfilePicture(
      BuildContext context, AuthProvider auth) async {
    final picker = ImagePicker();
    final image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      await auth.updateProfile(profilePicturePath: image.path);
      if (context.mounted) {
        _showSnackbar(context, '✅ Profile picture updated!');
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context, AuthProvider auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('LOGOUT',
                style:
                    TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.logout();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false);
      }
    }
  }

  Future<void> _confirmAction(BuildContext context, String title,
      String content, VoidCallback onConfirm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CONFIRM',
                style:
                    TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }

  void _showSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle()),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content, style: TextStyle()),
        actions: [
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }
}
