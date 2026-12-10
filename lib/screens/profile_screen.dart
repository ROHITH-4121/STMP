import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/task_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/planner_provider.dart';
import 'login_screen.dart';
import 'settings_screen.dart';
import 'dashboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final plannerProvider = Provider.of<PlannerProvider>(context);

    final completedCount = taskProvider.completedTasks.length;
    final pendingCount = taskProvider.pendingTasks.length;
    final totalCount = taskProvider.tasks.length;
    final completionRate =
        totalCount == 0 ? 0.0 : completedCount / totalCount;
    final habitInsights = plannerProvider.getHabitInsights();

    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'Analytics',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _showLogoutDialog(context, authProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header gradient with avatar ──────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    primary.withValues(alpha: 0.85),
                    primary.withValues(alpha: 0.4),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Column(
                children: [
                  // Avatar
                  Stack(
                    children: [
                      _buildProfileAvatar(authProvider, primary),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    authProvider.userName ?? 'User',
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    authProvider.userEmail ?? '',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      '⚡ Premium Member',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Stats row ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildStatCard(context, 'Completed', completedCount.toString(),
                      Icons.check_circle_outline, Colors.green),
                  const SizedBox(width: 12),
                  _buildStatCard(context, 'Pending', pendingCount.toString(),
                      Icons.pending_outlined, Colors.orange),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    context,
                    'Rate',
                    '${(completionRate * 100).round()}%',
                    Icons.analytics_outlined,
                    primary,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Productivity progress ────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.trending_up, color: primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Productivity Score',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(completionRate * 100).round()}/100',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: primary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: completionRate,
                          minHeight: 10,
                          backgroundColor:
                              primary.withValues(alpha: 0.12),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(primary),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        completionRate == 0
                            ? 'Start completing tasks to build your score!'
                            : completionRate < 0.5
                                ? 'Good start! Keep completing tasks.'
                                : completionRate < 0.8
                                    ? 'Great progress! You\'re on a roll!'
                                    : 'Excellent! You\'re a productivity champion!',
                        style: GoogleFonts.inter(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Analytics Quick Link ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DashboardScreen()),
                ),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primary.withValues(alpha: 0.12), primary.withValues(alpha: 0.04)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.bar_chart_rounded, color: primary, size: 26),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Full Analytics',
                                style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('Weekly charts & task breakdown',
                                style: GoogleFonts.inter(
                                    fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 14, color: primary.withValues(alpha: 0.6)),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
            _buildAchievementSection(context, completedCount),

            const SizedBox(height: 20),

            // ── AI Habit Insights ────────────────────────────────────
            if (habitInsights.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.psychology_outlined,
                                  color: primary, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'AI Habit Insights',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...habitInsights.map((insight) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.lightbulb_outline,
                                      size: 14,
                                      color: Colors.amber),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      insight,
                                      style: GoogleFonts.inter(
                                          fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // ── Quick Settings ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.settings_outlined, color: primary),
                        title: Text('App Settings',
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w500)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen())),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Motivational quote ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.04)
                      : primary.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: primary.withValues(alpha: 0.1)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.format_quote, color: primary),
                    const SizedBox(height: 8),
                    Text(
                      '"Productivity is being able to do things that you were never able to do before."',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                          fontStyle: FontStyle.italic, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text('— Franz Kafka',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(AuthProvider auth, Color primary) {
    final path = auth.profilePicturePath;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http')) {
        return CircleAvatar(
          radius: 52,
          backgroundColor: primary,
          backgroundImage: NetworkImage(path),
          onBackgroundImageError: (_, __) {},
        );
      }
      if (!kIsWeb && File(path).existsSync()) {
        return CircleAvatar(
          radius: 52,
          backgroundColor: primary,
          backgroundImage: FileImage(File(path)),
          onBackgroundImageError: (_, __) {},
        );
      }
    }
    return CircleAvatar(
      radius: 52,
      backgroundColor: Colors.white.withValues(alpha: 0.2),
      child: Text(
        auth.initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 32,
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value,
      IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: GoogleFonts.inter(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.8))),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementSection(BuildContext context, int completed) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.emoji_events_outlined,
                        color: primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text('Achievements',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _achievementBadge('🌅', 'Early Bird', completed >= 1),
                  _achievementBadge('⭐', 'Task Master', completed >= 10),
                  _achievementBadge('⚡', 'Fast Learner', completed >= 25),
                  _achievementBadge('🏆', 'Champion', completed >= 50),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _achievementBadge(String emoji, String label, bool active) {
    return Column(
      children: [
        Text(emoji,
            style: TextStyle(
                fontSize: 30,
                color: active ? null : Colors.grey.withValues(alpha: 0.3))),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: active ? null : Colors.grey.withValues(alpha: 0.5))),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Logout',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CANCEL')),
          TextButton(
            onPressed: () {
              authProvider.logout();
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false);
            },
            child: const Text('LOGOUT',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
