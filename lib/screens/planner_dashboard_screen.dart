import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../providers/planner_provider.dart';
import '../providers/task_provider.dart';
import 'planner_focus_screen.dart';
import 'planner_reports_screen.dart';
import 'planner_settings_screen.dart';

class PlannerDashboardScreen extends StatefulWidget {
  const PlannerDashboardScreen({super.key});

  @override
  State<PlannerDashboardScreen> createState() => _PlannerDashboardScreenState();
}

class _PlannerDashboardScreenState extends State<PlannerDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();

  final List<String> _quotes = [
    "Focus is a muscle, and you build it by exercising it.",
    "Productivity is never an accident. It is always the result of a commitment to excellence.",
    "Your future is created by what you do today, not tomorrow.",
    "Amateurs sit and wait for inspiration, the rest of us just get up and go to work.",
    "Simplicity is the ultimate sophistication in managing your time."
  ];

  late String _activeQuote;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _activeQuote = _quotes[DateTime.now().second % _quotes.length];
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddUrgentTaskDialog(BuildContext context, PlannerProvider planner) {
    final titleCtrl = TextEditingController();
    String priority = 'High';
    String category = 'Work';
    int duration = 45;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Urgent AI Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Task Title', prefixIcon: Icon(Icons.title)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: ['Low', 'Medium', 'High', 'Critical'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (val) => priority = val!,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: ['Study', 'Work', 'Health', 'Fitness', 'Personal', 'Shopping'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (val) => category = val!,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: duration,
              decoration: const InputDecoration(labelText: 'Duration (Minutes)'),
              items: [15, 30, 45, 60, 90, 120].map((d) => DropdownMenuItem(value: d, child: Text('$d min'))).toList(),
              onChanged: (val) => duration = val!,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () {
              if (titleCtrl.text.isEmpty) return;
              final entry = ScheduleEntry(
                id: 'task_${const Uuid().v4()}',
                title: titleCtrl.text,
                startTime: DateTime.now(),
                endTime: DateTime.now().add(Duration(minutes: duration)),
                category: category,
                type: 'task',
                priority: priority,
              );
              planner.optimizeScheduleOnNewTaskAdded(entry);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI re-scheduled your day to fit the new task!')));
            },
            child: const Text('ADD & PLAN'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planner = Provider.of<PlannerProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final stats = planner.getTodayStats();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Daily Planner', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights_outlined, color: Colors.blueAccent),
            tooltip: 'AI Insights',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PlannerReportsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            tooltip: 'Planner Settings',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PlannerSettingsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Regenerate',
            onPressed: () {
              planner.generateSchedule(taskProvider.tasks);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Schedule regenerated successfully!')));
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'reset') {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Reset Planner?'),
                    content: const Text('This will delete your onboarding answers and reset your schedule. Continue?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
                      TextButton(
                        onPressed: () {
                          planner.resetPlanner();
                          Navigator.pop(context);
                          Navigator.pop(context);
                        },
                        child: const Text('RESET', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reset', child: Row(children: [Icon(Icons.restart_alt, color: Colors.red), SizedBox(width: 8), Text('Reset Planner')])),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Greeting & Greeting Card
          _buildGreetingSection(stats),

          // Tab Bar for Views: Timeline, Calendar, Agenda
          TabBar(
            controller: _tabController,
            indicatorColor: Colors.blueAccent,
            labelColor: Colors.blueAccent,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.timeline), text: 'Timeline'),
              Tab(icon: Icon(Icons.calendar_today), text: 'Calendar'),
              Tab(icon: Icon(Icons.view_agenda), text: 'Agenda'),
            ],
          ),

          // Live Optimization Action Row
          _buildOptimizationPanel(planner),

          // Tab Contents
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTimelineView(planner),
                _buildCalendarView(planner),
                _buildAgendaView(planner),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingSection(Map<String, dynamic> stats) {
    final hour = DateTime.now().hour;
    String timeGreeting = "Good Morning";
    String greetingEmoji = "☀️";
    if (hour >= 12 && hour < 17) {
      timeGreeting = "Good Afternoon";
      greetingEmoji = "🌤️";
    } else if (hour >= 17) {
      timeGreeting = "Good Evening";
      greetingEmoji = "🌆";
    }

    final pScore = stats['productivityScore'] as int;

    // Get user name
    final planner = Provider.of<PlannerProvider>(context, listen: false);
    final userName = planner.settings.displayName;
    final completionPct = planner.completionPercentage;
    final freeMin = planner.freeMinutesRemaining;

    return Column(
      children: [
        // Main greeting card
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.withValues(alpha: 0.1), Colors.purple.withValues(alpha: 0.1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$greetingEmoji $timeGreeting, $userName!',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _activeQuote,
                          style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey.shade500, fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: CircularProgressIndicator(
                          value: pScore / 100,
                          strokeWidth: 5,
                          color: Colors.blueAccent,
                          backgroundColor: Colors.blueAccent.withValues(alpha: 0.1),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$pScore%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const Text('Score', style: TextStyle(fontSize: 9, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Completion progress bar
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Today\'s Progress', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                            Text('$completionPct%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: completionPct / 100),
                            duration: const Duration(milliseconds: 800),
                            builder: (_, v, __) => LinearProgressIndicator(
                              value: v,
                              backgroundColor: Colors.grey.withValues(alpha: 0.1),
                              color: Colors.blueAccent,
                              minHeight: 5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$freeMin min', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.green)),
                      Text('free', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),

        // Current / Next task hero strip
        _buildCurrentNextTaskRow(planner),

        // AI Insights banner (first insight only)
        _buildInsightBanner(planner),

        // Upcoming reminders row
        _buildUpcomingReminders(planner),
      ],
    );
  }

  Widget _buildCurrentNextTaskRow(PlannerProvider planner) {
    final current = planner.currentTask;
    final next = planner.nextTask;

    if (current == null && next == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          if (current != null)
            Expanded(
              child: _buildTaskHeroCard(
                label: 'NOW',
                title: current.title,
                category: current.category,
                color: Colors.blueAccent,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlannerFocusScreen(entry: current))),
              ),
            ),
          if (current != null && next != null) const SizedBox(width: 10),
          if (next != null)
            Expanded(
              child: _buildTaskHeroCard(
                label: 'NEXT',
                title: next.title,
                category: next.category,
                color: Colors.purple.shade400,
                onTap: null,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTaskHeroCard({required String label, required String title, required String category, required Color color, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(category, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.play_circle_filled, color: color, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightBanner(PlannerProvider planner) {
    final insights = planner.aiInsights;
    if (insights.isEmpty) return const SizedBox.shrink();
    final first = insights.first;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.amber, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(first, style: const TextStyle(fontSize: 12))),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlannerReportsScreen())),
            child: const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingReminders(PlannerProvider planner) {
    final reminders = planner.upcomingReminders;
    if (reminders.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 10),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: reminders.length,
        itemBuilder: (_, i) {
          final r = reminders[i];
          final timeStr = DateFormat('h:mm a').format(r.startTime);
          Color chipColor = r.type == 'meal' ? Colors.orange : Colors.teal;
          return Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: chipColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: chipColor.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(r.type == 'meal' ? Icons.restaurant : Icons.notifications_outlined, size: 14, color: chipColor),
                const SizedBox(width: 6),
                Text('${r.title} at $timeStr', style: TextStyle(fontSize: 11, color: chipColor, fontWeight: FontWeight.bold)),
              ],
            ),
          );
        },
      ),
    );
  }


  Widget _buildOptimizationPanel(PlannerProvider planner) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).cardColor.withValues(alpha: 0.5),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Icon(Icons.bolt, color: Colors.amber, size: 20),
            const SizedBox(width: 8),
            const Text('AI Engine Tools:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(width: 12),
            ActionChip(
              avatar: const Icon(Icons.add, size: 14),
              label: const Text('Insert Task'),
              onPressed: () => _showAddUrgentTaskDialog(context, planner),
            ),
            const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(Icons.timer_outlined, size: 14),
              label: const Text('Delay Task'),
              onPressed: () {
                final active = planner.schedule.firstWhere((e) => !e.isCompleted && e.type == 'task', orElse: () => ScheduleEntry(id: '', title: '', startTime: DateTime.now(), endTime: DateTime.now(), category: '', type: ''));
                if (active.id.isNotEmpty) {
                  planner.optimizeScheduleOnTaskDelayed(active.id, 15);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delayed "${active.title}" by 15 mins. Remaining slots adjusted.')));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No active tasks scheduled to delay.')));
                }
              },
            ),
            const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(Icons.cancel_outlined, size: 14),
              label: const Text('Cancel Block'),
              onPressed: () {
                final firstWork = planner.schedule.firstWhere((e) => !e.isCompleted && e.type == 'work_session', orElse: () => ScheduleEntry(id: '', title: '', startTime: DateTime.now(), endTime: DateTime.now(), category: '', type: ''));
                if (firstWork.id.isNotEmpty) {
                  planner.optimizeScheduleOnMeetingCancelled(firstWork.id);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cancelled "${firstWork.title}". AI updated schedule.')));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No routine work blocks to cancel.')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // VIEW 1: TIMELINE VIEW
  // ----------------------------------------------------
  Widget _buildTimelineView(PlannerProvider planner, {DateTime? filterDate}) {
    final list = filterDate == null
        ? planner.schedule
        : planner.scheduleForDate(filterDate);
    if (list.isEmpty) {
      if (filterDate != null) {
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.event_available_outlined, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                Text(
                  'No schedule for ${DateFormat('MMM d, yyyy').format(filterDate)}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: planner.isGenerating
                      ? null
                      : () => planner.generateScheduleForDate(filterDate, taskProvider.tasks),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text('Generate for ${DateFormat('MMM d').format(filterDate)}'),
                ),
              ],
            ),
          ),
        );
      }
      return const Center(child: Text('No schedule generated yet. Please generate or complete onboarding.'));
    }

    return ListView.builder(
      itemCount: list.length,
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemBuilder: (context, index) {
        final entry = list[index];
        final isLast = index == list.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Side: Time marker
            Container(
              width: 80,
              padding: const EdgeInsets.only(left: 16, top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    DateFormat('h:mm a').format(entry.startTime),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    '${entry.endTime.difference(entry.startTime).inMinutes}m',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
            // Middle: Vertical indicator line
            Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 14),
                  decoration: BoxDecoration(
                    color: entry.isCompleted ? Colors.green : _getCategoryColor(entry.category),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 80,
                    color: Colors.grey.withValues(alpha: 0.2),
                  ),
              ],
            ),
            // Right Side: Card details
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: entry.isCompleted 
                        ? Colors.green.withValues(alpha: 0.2) 
                        : _getCategoryColor(entry.category).withValues(alpha: 0.15)
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  entry.title,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    decoration: entry.isCompleted ? TextDecoration.lineThrough : null,
                                    color: entry.isCompleted ? Colors.grey : null,
                                  ),
                                ),
                              ),
                              if (entry.priority == 'High' || entry.priority == 'Critical') ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text('HIGH', style: TextStyle(color: Colors.red, fontSize: 8, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${entry.category} • ${entry.type.toUpperCase()}',
                            style: TextStyle(color: Colors.grey.withValues(alpha: 0.8), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    _buildEntryActionButton(entry, planner),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ----------------------------------------------------
  // VIEW 2: CALENDAR VIEW
  // ----------------------------------------------------
  Widget _buildCalendarView(PlannerProvider planner) {
    return Column(
      children: [
        // Horizontal calendar days selector
        Container(
          height: 90,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            itemBuilder: (context, index) {
              final day = DateTime.now().add(Duration(days: index - 3));
              final isSelected = DateUtils.isSameDay(day, _selectedDate);
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedDate = day);
                },
                child: Container(
                  width: 55,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.blueAccent : Colors.blueAccent.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isSelected ? Colors.blueAccent : Colors.blueAccent.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('E').format(day).toUpperCase(),
                        style: TextStyle(color: isSelected ? Colors.white70 : Colors.grey, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        day.day.toString(),
                        style: TextStyle(color: isSelected ? Colors.white : null, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Divider(),
        Expanded(child: _buildTimelineView(planner, filterDate: _selectedDate)),
      ],
    );
  }

  // ----------------------------------------------------
  // VIEW 3: AGENDA VIEW
  // ----------------------------------------------------
  Widget _buildAgendaView(PlannerProvider planner) {
    final list = planner.schedule;
    if (list.isEmpty) {
      return const Center(child: Text('No schedule generated yet. Please generate or complete onboarding.'));
    }

    // Categorize entries by parts of the day: Morning, Afternoon, Evening, Night
    final morningList = list.where((e) => e.startTime.hour < 12).toList();
    final afternoonList = list.where((e) => e.startTime.hour >= 12 && e.startTime.hour < 17).toList();
    final eveningList = list.where((e) => e.startTime.hour >= 17 && e.startTime.hour < 21).toList();
    final nightList = list.where((e) => e.startTime.hour >= 21).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (morningList.isNotEmpty) _buildAgendaSection('Morning', Icons.wb_sunny_outlined, Colors.orangeAccent, morningList, planner),
        if (afternoonList.isNotEmpty) _buildAgendaSection('Afternoon', Icons.sunny, Colors.amber, afternoonList, planner),
        if (eveningList.isNotEmpty) _buildAgendaSection('Evening', Icons.dark_mode_outlined, Colors.indigoAccent, eveningList, planner),
        if (nightList.isNotEmpty) _buildAgendaSection('Night', Icons.bed_outlined, Colors.purpleAccent, nightList, planner),
      ],
    );
  }

  Widget _buildAgendaSection(String title, IconData icon, Color color, List<ScheduleEntry> entries, PlannerProvider planner) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color),
              ),
            ],
          ),
        ),
        ...entries.map((entry) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  entry.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: entry.isCompleted ? Colors.green : _getCategoryColor(entry.category),
                ),
                title: Text(
                  entry.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    decoration: entry.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  '${DateFormat('h:mm a').format(entry.startTime)} - ${DateFormat('h:mm a').format(entry.endTime)}',
                ),
                trailing: _buildEntryActionButton(entry, planner),
              ),
            )),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildEntryActionButton(ScheduleEntry entry, PlannerProvider planner) {
    if (entry.isCompleted) {
      return const Icon(Icons.done_all, color: Colors.green);
    }

    if (entry.type == 'task') {
      return IconButton(
        icon: const Icon(Icons.play_circle_fill, color: Colors.blueAccent, size: 28),
        onPressed: () {
          // Open Focus Mode
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => PlannerFocusScreen(entry: entry)),
          );
        },
      );
    }

    // Default: Checkbox to complete manual routine blocks
    return IconButton(
      icon: const Icon(Icons.check_box_outline_blank, color: Colors.grey),
      onPressed: () {
        // Complete block
        planner.optimizeScheduleOnTaskFinishedEarly(entry.id, DateTime.now());
      },
    );
  }

  Color _getCategoryColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'work':
        return Colors.blue;
      case 'study':
        return Colors.purple;
      case 'health':
      case 'fitness':
        return Colors.green;
      case 'personal':
        return Colors.orange;
      case 'shopping':
        return Colors.pink;
      default:
        return Colors.teal;
    }
  }
}
