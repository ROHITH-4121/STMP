import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/planner_provider.dart';
import '../providers/task_provider.dart';
import '../models/planner_settings_model.dart';
import '../helpers/custom_goal_dialog.dart';

/// Dedicated Planner Settings Screen — edit all AI planner preferences
/// without re-running the full onboarding flow.
class PlannerSettingsScreen extends StatefulWidget {
  const PlannerSettingsScreen({super.key});

  @override
  State<PlannerSettingsScreen> createState() => _PlannerSettingsScreenState();
}

class _PlannerSettingsScreenState extends State<PlannerSettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late PlannerSettingsModel _settings;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    final planner = Provider.of<PlannerProvider>(context, listen: false);
    // Deep copy to avoid mutating provider's live state before saving
    _settings = PlannerSettingsModel.fromJson(planner.settings.toJson());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _markChanged() => setState(() => _hasChanges = true);

  Future<void> _addCustomGoal() async {
    final goal = await showCustomGoalDialog(context);
    if (goal == null || !mounted) return;
    final alreadyAdded = _settings.goals.any(
      (existing) => existing.toLowerCase() == goal.toLowerCase(),
    );
    setState(() {
      if (!alreadyAdded) _settings.goals = [..._settings.goals, goal];
      _hasChanges = true;
    });
  }

  Future<void> _saveSettings() async {
    final planner = Provider.of<PlannerProvider>(context, listen: false);
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    await planner.saveOnboarding(_settings);
    await planner.generateSchedule(taskProvider.tasks);
    if (!mounted) return;
    setState(() => _hasChanges = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings saved! Regenerating your schedule... ✨'),
        backgroundColor: Colors.blueAccent,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _pickTime(
      String label, String currentValue, Function(String) onPicked) async {
    final parts = currentValue.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
        context: context, initialTime: initial, helpText: label);
    if (picked != null) {
      final h = picked.hour.toString().padLeft(2, '0');
      final m = picked.minute.toString().padLeft(2, '0');
      setState(() {
        onPicked('$h:$m');
        _hasChanges = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planner Settings',
            style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          labelColor: Colors.blueAccent,
          unselectedLabelColor: Colors.grey,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.access_time), text: 'Routine'),
            Tab(icon: Icon(Icons.work_outline), text: 'Work'),
            Tab(icon: Icon(Icons.favorite_border), text: 'Health'),
            Tab(icon: Icon(Icons.psychology_outlined), text: 'AI Coach'),
          ],
        ),
        actions: [
          if (_hasChanges)
            TextButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.check, color: Colors.white),
              label: const Text('Save',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRoutineTab(),
          _buildWorkTab(),
          _buildHealthTab(),
          _buildAICoachTab(),
        ],
      ),
      bottomNavigationBar: _hasChanges
          ? Container(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.auto_awesome, color: Colors.white),
                label: const Text('Save & Regenerate Schedule',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.white)),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            )
          : null,
    );
  }

  // ── Tab 1: Routine ────────────────────────────────────────────────────────
  Widget _buildRoutineTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Daily Schedule'),
          _timeTile('Wake Up Time ☀️', _settings.wakeUpTime,
              (v) => _settings.wakeUpTime = v),
          _timeTile('Sleep Time 🌙', _settings.sleepTime,
              (v) => _settings.sleepTime = v),
          const SizedBox(height: 16),
          _sectionTitle('Working Days'),
          const SizedBox(height: 8),
          _buildWorkingDaysPicker(),
          const SizedBox(height: 16),
          _sectionTitle('Profile Info'),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: _settings.nickname,
            decoration: const InputDecoration(
                labelText: 'Name / Nickname',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder()),
            onChanged: (v) {
              _settings.nickname = v;
              _markChanged();
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _settings.occupation,
            decoration: const InputDecoration(
                labelText: 'Occupation / Field of Study',
                prefixIcon: Icon(Icons.work_outline),
                border: OutlineInputBorder()),
            onChanged: (v) {
              _settings.occupation = v;
              _markChanged();
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: const [
              'student',
              'professional',
              'freelancer',
              'other'
            ].contains(_settings.userType)
                ? _settings.userType
                : 'professional',
            decoration: const InputDecoration(
                labelText: 'I am a...',
                prefixIcon: Icon(Icons.badge),
                border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'student', child: Text('Student 🎓')),
              DropdownMenuItem(
                  value: 'professional',
                  child: Text('Working Professional 💼')),
              DropdownMenuItem(
                  value: 'freelancer', child: Text('Freelancer 🚀')),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: (v) {
              setState(() {
                _settings.userType = v!;
                _hasChanges = true;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWorkingDaysPicker() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final dayNum = i + 1;
        final isSelected = _settings.workingDays.contains(dayNum);
        return GestureDetector(
          onTap: () {
            setState(() {
              final updated = List<int>.from(_settings.workingDays);
              if (isSelected) {
                updated.remove(dayNum);
              } else {
                updated.add(dayNum);
              }
              _settings.workingDays = updated;
              _hasChanges = true;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 42,
            height: 52,
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.blueAccent
                  : Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: isSelected
                      ? Colors.blueAccent
                      : Colors.grey.withValues(alpha: 0.15)),
            ),
            child: Center(
              child: Text(days[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.grey,
                  )),
            ),
          ),
        );
      }),
    );
  }

  // ── Tab 2: Work ───────────────────────────────────────────────────────────
  Widget _buildWorkTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Work / College Hours'),
          _timeTile('Leave Home 🚌', _settings.leaveTime,
              (v) => _settings.leaveTime = v),
          _timeTile('Return Home 🏠', _settings.returnTime,
              (v) => _settings.returnTime = v),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: const ['Office', 'Home', 'Hybrid', 'College']
                    .contains(_settings.workMode)
                ? _settings.workMode
                : 'Office',
            decoration: const InputDecoration(
                labelText: 'Work Mode',
                prefixIcon: Icon(Icons.business),
                border: OutlineInputBorder()),
            items: ['Office', 'Home', 'Hybrid', 'College']
                .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                .toList(),
            onChanged: (v) {
              setState(() {
                _settings.workMode = v!;
                _hasChanges = true;
              });
            },
          ),
          const SizedBox(height: 16),
          _slider('Commute Duration', _settings.commuteMinutes, 0, 120, 12,
              (v) => _settings.commuteMinutes = v),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Work/Study on Weekends',
                style: TextStyle(fontWeight: FontWeight.bold)),
            value: _settings.workOnWeekends,
            activeThumbColor: Colors.blueAccent,
            onChanged: (v) {
              setState(() {
                _settings.workOnWeekends = v;
                _hasChanges = true;
              });
            },
          ),
        ],
      ),
    );
  }

  // ── Tab 3: Health ─────────────────────────────────────────────────────────
  Widget _buildHealthTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Meals'),
          _slider('Breakfast 🍳', _settings.breakfastMinutes, 0, 60, 6,
              (v) => _settings.breakfastMinutes = v),
          _slider('Lunch 🍱', _settings.lunchMinutes, 0, 90, 9,
              (v) => _settings.lunchMinutes = v),
          _slider('Dinner 🍽️', _settings.dinnerMinutes, 0, 90, 9,
              (v) => _settings.dinnerMinutes = v),
          const Divider(height: 32),
          _sectionTitle('Morning Prep'),
          _slider('Bath 🚿', _settings.bathMinutes, 0, 60, 6,
              (v) => _settings.bathMinutes = v),
          _slider('Getting Ready 👔', _settings.readyMinutes, 0, 60, 6,
              (v) => _settings.readyMinutes = v),
          const Divider(height: 32),
          _sectionTitle('Exercise & Wellness'),
          _slider('Exercise 💪', _settings.exerciseMinutes, 0, 120, 12,
              (v) => _settings.exerciseMinutes = v),
          _slider('Meditation 🧘', _settings.meditationMinutes, 0, 60, 6,
              (v) => _settings.meditationMinutes = v),
          _slider('Reading 📖', _settings.readingMinutes, 0, 120, 12,
              (v) => _settings.readingMinutes = v),
          _slider('Family Time ❤️', _settings.familyTimeMinutes, 0, 120, 12,
              (v) => _settings.familyTimeMinutes = v),
        ],
      ),
    );
  }

  // ── Tab 4: AI Coach ───────────────────────────────────────────────────────
  Widget _buildAICoachTab() {
    const goalsList = [
      'Learn Programming',
      'Improve Coding',
      'Learn AI',
      'Prepare for Exams',
      'Reading',
      'Meditation',
      'Gym',
      'Weight Loss',
      'Gain Muscle',
      'Personal Projects',
      'Reduce Screen Time',
      'Improve Sleep',
    ];
    final customGoals =
        _settings.goals.where((goal) => !goalsList.contains(goal)).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Productivity'),
          _slider('Focus Session', _settings.focusDuration, 15, 120, 7,
              (v) => _settings.focusDuration = v,
              unit: 'min'),
          _slider('Break Duration', _settings.breakDuration, 5, 30, 5,
              (v) => _settings.breakDuration = v,
              unit: 'min'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: const ['Morning', 'Afternoon', 'Evening', 'Night']
                    .contains(_settings.peakProductivity)
                ? _settings.peakProductivity
                : 'Morning',
            decoration: const InputDecoration(
                labelText: 'Peak Productivity Time',
                prefixIcon: Icon(Icons.bolt),
                border: OutlineInputBorder()),
            items: ['Morning', 'Afternoon', 'Evening', 'Night']
                .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                .toList(),
            onChanged: (v) {
              setState(() {
                _settings.peakProductivity = v!;
                _hasChanges = true;
              });
            },
          ),
          const SizedBox(height: 24),
          _sectionTitle('Smart Reminders'),
          _reminderTile('💧 Hydration Reminders', _settings.remindWater,
              (v) => _settings.remindWater = v),
          _reminderTile('🧘 Stretching Breaks', _settings.remindStretching,
              (v) => _settings.remindStretching = v),
          _reminderTile('💪 Exercise Reminder', _settings.remindExercise,
              (v) => _settings.remindExercise = v),
          _reminderTile('🌙 Sleep Reminder', _settings.remindSleep,
              (v) => _settings.remindSleep = v),
          _reminderTile('💊 Medication Reminder', _settings.remindMedication,
              (v) => _settings.remindMedication = v),
          const SizedBox(height: 24),
          _sectionTitle('Personal Goals'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...goalsList.map((g) {
                final isSelected = _settings.goals.contains(g);
                return FilterChip(
                  label: Text(g),
                  selected: isSelected,
                  selectedColor: Colors.blueAccent.withValues(alpha: 0.2),
                  checkmarkColor: Colors.blueAccent,
                  onSelected: (v) {
                    setState(() {
                      final list = List<String>.from(_settings.goals);
                      if (v) {
                        list.add(g);
                      } else {
                        list.remove(g);
                      }
                      _settings.goals = list;
                      _hasChanges = true;
                    });
                  },
                );
              }),
              FilterChip(
                label: const Text('Other'),
                selected: customGoals.isNotEmpty,
                selectedColor: Colors.blueAccent.withValues(alpha: 0.2),
                checkmarkColor: Colors.blueAccent,
                onSelected: (_) => _addCustomGoal(),
              ),
              ...customGoals.map(
                (goal) => InputChip(
                  label: Text(goal),
                  selected: true,
                  selectedColor: Colors.blueAccent.withValues(alpha: 0.15),
                  onDeleted: () => setState(() {
                    _settings.goals.remove(goal);
                    _hasChanges = true;
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Shared Helpers ────────────────────────────────────────────────────────
  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.blueAccent)),
    );
  }

  Widget _timeTile(String label, String value, Function(String) onPicked) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: GestureDetector(
        onTap: () => _pickTime(label, value, onPicked),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                  fontSize: 15)),
        ),
      ),
      onTap: () => _pickTime(label, value, onPicked),
    );
  }

  Widget _slider(String label, int value, double min, double max, int divisions,
      Function(int) onChanged,
      {String unit = 'min'}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text('$value $unit',
                style: const TextStyle(
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: value.toDouble().clamp(min, max),
          activeColor: Colors.blueAccent,
          onChanged: (v) {
            setState(() {
              onChanged(v.round());
              _hasChanges = true;
            });
          },
        ),
      ],
    );
  }

  Widget _reminderTile(String title, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      value: value,
      activeThumbColor: Colors.blueAccent,
      onChanged: (v) {
        setState(() {
          onChanged(v);
          _hasChanges = true;
        });
      },
    );
  }
}
