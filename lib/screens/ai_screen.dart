import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/planner_provider.dart';
import '../helpers/ai_helper.dart';
import 'planner_onboarding_screen.dart';
import 'planner_dashboard_screen.dart';
import 'planner_reports_screen.dart';
import 'planner_settings_screen.dart';

class AIScreen extends StatelessWidget {
  const AIScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = Provider.of<PlannerProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final stats = planner.getTodayStats();
    final pScore = stats['productivityScore'] as int;
    final tasksCompleted = stats['tasksCompleted'] as int;
    final freeMin = planner.freeMinutesRemaining;
    final insights = planner.aiInsights;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Smart Recommendation Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 40),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('AI Smart Recommendation',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 8),
                        Consumer<TaskProvider>(
                          builder: (context, provider, child) {
                            return Text(
                              AIHelper.getSmartSuggestion(provider.tasks),
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Stats Row
            Row(
              children: [
                Expanded(child: _buildStatCard('Productivity', '$pScore%', Icons.bolt, Colors.blueAccent)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Tasks Done', '$tasksCompleted', Icons.task_alt, Colors.green)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Free Time', '${freeMin}m', Icons.hourglass_bottom, Colors.orange)),
              ],
            ),
            const SizedBox(height: 20),

            // Flagship AI Planner Card
            _buildPlannerCard(context, planner, taskProvider),
            const SizedBox(height: 20),

            // Quick Action Cards
            Row(
              children: [
                Expanded(
                  child: _buildShortcutCard(
                    context,
                    icon: Icons.insights_outlined,
                    label: 'AI Coach\nInsights',
                    color: const Color(0xFF8B5CF6),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerReportsScreen())),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildShortcutCard(
                    context,
                    icon: Icons.tune_outlined,
                    label: 'Planner\nSettings',
                    color: const Color(0xFF06B6D4),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerSettingsScreen())),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // AI Insights Preview (first 2)
            if (insights.isNotEmpty) ...[
              Text('Latest AI Insights', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...insights.take(2).toList().asMap().entries.map((e) {
                final colors = [const Color(0xFF10B981), const Color(0xFFF59E0B)];
                final c = colors[e.key % 2];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline, color: c, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(e.value, style: const TextStyle(fontSize: 13, height: 1.4))),
                    ],
                  ),
                );
              }),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerReportsScreen())),
                child: const Text('View all AI coaching insights →', style: TextStyle(color: Colors.blueAccent)),
              ),
              const SizedBox(height: 20),
            ],

            // Productivity Tips
            Text('Productivity Tips', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildTipCard(context, Icons.timer, 'Pomodoro Technique', 'Work 25 min, rest 5 min. 4 cycles = 1 long break.'),
            _buildTipCard(context, Icons.priority_high, 'Eat the Frog', 'Do your hardest task first thing each morning.'),
            _buildTipCard(context, Icons.batch_prediction, 'Task Batching', 'Group similar tasks together to stay in deep flow.'),
            _buildTipCard(context, Icons.block, 'Time Blocking', 'Schedule every hour with purpose — including rest.'),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildPlannerCard(BuildContext context, PlannerProvider planner, TaskProvider taskProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blueAccent.withValues(alpha: 0.1), Colors.purpleAccent.withValues(alpha: 0.1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_month, color: Colors.cyanAccent, size: 26),
              SizedBox(width: 12),
              Text('AI Personal Daily Planner', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.blueAccent)),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Get a personalized daily schedule optimized for productivity, health, and work-life balance. Your AI productivity coach schedules meals, focus blocks, breaks, and coaching reminders.',
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    if (planner.isOnboarded) {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerDashboardScreen()));
                    } else {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerOnboardingScreen()));
                    }
                  },
                  icon: const Icon(Icons.auto_awesome, color: Colors.white),
                  label: Text(
                    planner.isOnboarded ? 'OPEN PLANNER' : 'SETUP PLANNER',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (planner.isOnboarded) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    planner.generateSchedule(taskProvider.tasks);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Schedule regenerated! ✨')));
                  },
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Regen'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutCard(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color), maxLines: 2)),
            Icon(Icons.arrow_forward_ios, color: color.withValues(alpha: 0.5), size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildTipCard(BuildContext context, IconData icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.grey.withValues(alpha: 0.08))),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: Colors.blueAccent, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
