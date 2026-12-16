import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/planner_provider.dart';
import '../providers/task_provider.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tasks = context.watch<TaskProvider>();
    final planner = context.watch<PlannerProvider>();
    final completed = tasks.completedTasks.length;
    final pending = tasks.pendingTasks.length;
    final total = tasks.tasks.length;
    final completionRate = total == 0 ? 0.0 : completed / total;
    final insights = planner.getHabitInsights();
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      appBar: isWide
          ? null
          : AppBar(
              title: const Text('Profile'),
              actions: [
                IconButton(
                  tooltip: 'Analytics',
                  onPressed: () => _open(context, const DashboardScreen()),
                  icon: const Icon(Icons.bar_chart_rounded),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => _open(context, const SettingsScreen()),
                  icon: const Icon(Icons.settings_outlined),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () => _showLogoutDialog(context, auth),
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop =
              isWide && constraints.maxWidth >= 850;
          final maxContentWidth = desktop ? 1240.0 : 820.0;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? 36 : 20,
              vertical: desktop ? 32 : 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (desktop) ...[
                      _buildPageHeading(context, auth),
                      const SizedBox(height: 26),
                    ],
                    _buildIdentityCard(context, auth, desktop),
                    const SizedBox(height: 24),
                    if (desktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              children: [
                                _buildSectionHeading(
                                  context,
                                  'Your activity',
                                  'A snapshot of your task progress',
                                ),
                                const SizedBox(height: 14),
                                _buildStats(context, completed, pending,
                                    completionRate),
                                const SizedBox(height: 20),
                                _buildProductivityCard(
                                  context,
                                  completionRate,
                                  completed,
                                  pending,
                                ),
                                if (insights.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  _buildInsightsCard(context, insights),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                _buildAchievementsCard(context, completed),
                                const SizedBox(height: 20),
                                _buildQuickActionsCard(context),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _buildSectionHeading(
                        context,
                        'Your activity',
                        'A snapshot of your task progress',
                      ),
                      const SizedBox(height: 14),
                      _buildStats(context, completed, pending, completionRate),
                      const SizedBox(height: 20),
                      _buildProductivityCard(
                        context,
                        completionRate,
                        completed,
                        pending,
                      ),
                      const SizedBox(height: 20),
                      _buildAchievementsCard(context, completed),
                      if (insights.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildInsightsCard(context, insights),
                      ],
                      const SizedBox(height: 20),
                      _buildQuickActionsCard(context),
                    ],
                    const SizedBox(height: 32),
                    Center(
                      child: Text(
                        'Your productivity, at a glance',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPageHeading(BuildContext context, AuthProvider auth) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ACCOUNT',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Profile overview',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your account and review your productivity.',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _open(context, const DashboardScreen()),
          icon: const Icon(Icons.bar_chart_rounded, size: 18),
          label: const Text('Analytics'),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: () => _open(context, const SettingsScreen()),
          icon: const Icon(Icons.settings_outlined, size: 18),
          label: const Text('Settings'),
        ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: 'Sign out',
          onPressed: () => _showLogoutDialog(context, auth),
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    );
  }

  Widget _buildIdentityCard(
    BuildContext context,
    AuthProvider auth,
    bool desktop,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return _surfaceCard(
      context,
      padding: EdgeInsets.all(desktop ? 26 : 20),
      child: Row(
        children: [
          _buildProfileAvatar(auth, primary, desktop ? 42 : 32),
          SizedBox(width: desktop ? 20 : 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.userName ?? 'User',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: desktop ? 22 : 18,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  auth.userEmail ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PERSONAL ACCOUNT',
                    style: TextStyle(
                      color: primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (desktop) ...[
            const SizedBox(width: 16),
            OutlinedButton.icon(
              onPressed: () => _open(context, const SettingsScreen()),
              icon: const Icon(Icons.manage_accounts_outlined, size: 18),
              label: const Text('Account settings'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeading(
    BuildContext context,
    String title,
    String subtitle,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildStats(
    BuildContext context,
    int completed,
    int pending,
    double rate,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 12.0;
        final columns = constraints.maxWidth < 520 ? 1 : 3;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: width,
              child: _metricCard(
                context,
                'Completed tasks',
                completed.toString(),
                Icons.check_circle_outline_rounded,
                const Color(0xFF168A66),
              ),
            ),
            SizedBox(
              width: width,
              child: _metricCard(
                context,
                'Pending tasks',
                pending.toString(),
                Icons.pending_actions_rounded,
                const Color(0xFFC27B17),
              ),
            ),
            SizedBox(
              width: width,
              child: _metricCard(
                context,
                'Completion rate',
                '${(rate * 100).round()}%',
                Icons.show_chart_rounded,
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metricCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color accent,
  ) {
    final theme = Theme.of(context);
    return _surfaceCard(
      context,
      padding: const EdgeInsets.all(17),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductivityCard(
    BuildContext context,
    double rate,
    int completed,
    int pending,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final score = (rate * 100).round();
    final description = completed == 0
        ? 'Complete a task to start building your progress.'
        : pending == 0
            ? 'All caught up. Great work keeping your list clear.'
            : 'Keep moving through your task list to improve your completion rate.';
    return _surfaceCard(
      context,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _sectionIcon(context, Icons.trending_up_rounded),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  'Productivity score',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '$score%',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: rate,
              minHeight: 9,
              backgroundColor: primary.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(primary),
            ),
          ),
          const SizedBox(height: 11),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementsCard(BuildContext context, int completed) {
    final theme = Theme.of(context);
    final achievements = [
      ('🌅', 'Early bird', completed >= 1),
      ('⭐', 'Task master', completed >= 10),
      ('⚡', 'Fast learner', completed >= 25),
      ('🏆', 'Champion', completed >= 50),
    ];
    return _surfaceCard(
      context,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _sectionIcon(context, Icons.emoji_events_outlined),
              const SizedBox(width: 11),
              Text(
                'Achievements',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: achievements
                .map((achievement) => _achievementTile(
                      context,
                      achievement.$1,
                      achievement.$2,
                      achievement.$3,
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _achievementTile(
    BuildContext context,
    String emoji,
    String label,
    bool active,
  ) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Container(
      width: 132,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primary.withValues(alpha: 0.07)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: active
              ? theme.colorScheme.primary.withValues(alpha: 0.18)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: active ? 1 : 0.42,
            child: Text(emoji, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? theme.colorScheme.onSurface : muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCard(BuildContext context, List<String> insights) {
    final theme = Theme.of(context);
    return _surfaceCard(
      context,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _sectionIcon(context, Icons.auto_awesome_outlined),
              const SizedBox(width: 11),
              Text(
                'Habit insights',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...insights.map(
            (insight) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 17,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      insight,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsCard(BuildContext context) {
    final theme = Theme.of(context);
    return _surfaceCard(
      context,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick links',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          _quickAction(
            context,
            Icons.bar_chart_rounded,
            'View analytics',
            'Review task trends and activity',
            () => _open(context, const DashboardScreen()),
          ),
          Divider(height: 18, color: theme.colorScheme.outlineVariant),
          _quickAction(
            context,
            Icons.settings_outlined,
            'App settings',
            'Preferences and account options',
            () => _open(context, const SettingsScreen()),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            _sectionIcon(context, icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionIcon(BuildContext context, IconData icon) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: primary, size: 18),
    );
  }

  Widget _surfaceCard(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  }) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: theme.brightness == Brightness.dark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.035),
                  blurRadius: 18,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _buildProfileAvatar(AuthProvider auth, Color primary, double radius) {
    final path = auth.profilePicturePath;
    if (path != null && path.startsWith('http')) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: primary.withValues(alpha: 0.12),
        backgroundImage: NetworkImage(path),
        onBackgroundImageError: (_, __) {},
      );
    }
    if (path != null && path.isNotEmpty && !kIsWeb) {
      final file = File(path);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: radius,
          backgroundColor: primary.withValues(alpha: 0.12),
          backgroundImage: FileImage(file),
          onBackgroundImageError: (_, __) {},
        );
      }
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: primary.withValues(alpha: 0.1),
      child: Text(
        auth.initials,
        style: TextStyle(
          fontSize: radius * 0.58,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _showLogoutDialog(BuildContext context, AuthProvider auth) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () {
              auth.logout();
              Navigator.pop(dialogContext);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
