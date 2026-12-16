import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/planner_provider.dart';
import '../helpers/ai_helper.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';
import 'planner_onboarding_screen.dart';
import 'planner_dashboard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final plannerProvider = Provider.of<PlannerProvider>(context);
    final primary = Theme.of(context).colorScheme.primary;
    final width = MediaQuery.sizeOf(context).width;
    final gridColumns =
        width < 600 ? 2 : (width / 300).floor().clamp(2, 5).toInt();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180.0,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text('Smart Task Manager',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.white)),
              titlePadding: const EdgeInsets.only(left: 20.0, bottom: 16.0),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primary,
                      primary.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${authProvider.userName ?? 'User'}! 👋',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('EEEE, MMMM d').format(DateTime.now()),
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 36.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAIRecommendation(context),
                  const SizedBox(height: 24),
                  _buildTodayPlanSection(
                    context,
                    plannerProvider,
                    Provider.of<TaskProvider>(context),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Today's Tasks",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Consumer<TaskProvider>(
                        builder: (context, provider, _) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${provider.pendingTasks.length} Pending',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Tasks List / Grid / Empty state
          Consumer<TaskProvider>(
            builder: (context, provider, child) {
              if (provider.isLoadingUserData) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final pending = provider.pendingTasks;
              if (pending.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child:
                                Icon(Icons.task_alt, size: 64, color: primary),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            "You're all caught up! 🎉",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "No pending tasks right now. Enjoy your day or add a new task to stay productive.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const AddTaskScreen()),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Add a Task'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              if (themeProvider.gridView) {
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: gridColumns,
                      mainAxisExtent: width < 600 ? 220 : 230,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          TaskCard(task: pending[index], gridLayout: true),
                      childCount: pending.length,
                    ),
                  ),
                );
              }

              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => TaskCard(task: pending[index]),
                  childCount: pending.length,
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddTaskScreen()),
        ),
        label: const Text('Add Task'),
        icon: const Icon(Icons.add),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildTodayPlanSection(
    BuildContext context,
    PlannerProvider planner,
    TaskProvider taskProvider,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    if (!planner.isOnboarded) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: primary.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set up your personal planner',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tell the planner about your routine, work hours, and goals. It will build a daily plan around your tasks.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PlannerOnboardingScreen(),
                ),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Set up planner'),
            ),
          ],
        ),
      );
    }

    final entries = planner
        .scheduleForDate(DateTime.now())
        .where((entry) => entry.type == 'task')
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    if (entries.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Expanded(
                child: Text('Your plan for today is not generated yet.')),
            TextButton(
              onPressed: planner.isGenerating
                  ? null
                  : () => planner.generateSchedule(taskProvider.tasks),
              child: Text(planner.isGenerating ? 'Planning…' : 'Plan my day'),
            ),
          ],
        ),
      );
    }

    final completedCount = entries.where((entry) => entry.isCompleted).length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's AI Plan",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
              ),
              Text('$completedCount/${entries.length} done'),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlannerDashboardScreen(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${entries.length - completedCount} tasks planned for today. Open the planner to see their schedule.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIRecommendation(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Consumer<TaskProvider>(
      builder: (context, provider, child) {
        final suggestion = AIHelper.getSmartSuggestion(provider.tasks);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                primary.withValues(alpha: 0.12),
                primary.withValues(alpha: 0.04),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: primary.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'AI Smart Insights',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                suggestion,
                style: TextStyle(fontSize: 14, height: 1.4),
              ),
            ],
          ),
        );
      },
    );
  }
}
