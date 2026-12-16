import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../providers/planner_provider.dart';
import '../providers/task_provider.dart';
import '../models/task_model.dart';
import '../helpers/custom_goal_dialog.dart';
import 'planner_dashboard_screen.dart';

class PlannerOnboardingScreen extends StatefulWidget {
  const PlannerOnboardingScreen({super.key});

  @override
  State<PlannerOnboardingScreen> createState() =>
      _PlannerOnboardingScreenState();
}

class _PlannerOnboardingScreenState extends State<PlannerOnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 8;

  late AnimationController _headerAnim;
  late Animation<double> _headerFade;

  // Onboarding Data
  final PlannerSettings _tempSettings = PlannerSettings();
  final List<Task> _tempTasks = [];
  final _taskNameCtrl = TextEditingController();
  String _taskPriority = 'Medium';
  String _taskCategory = 'Work';
  int _taskDuration = 60;
  DateTime _taskDeadline = DateTime.now().add(const Duration(days: 1));

  // Step titles & icons
  static const _stepTitles = [
    'About You',
    'Daily Routine',
    'Work & Travel',
    'Health & Lifestyle',
    'Productivity Blueprint',
    'Personal Goals',
    'Reminders',
    'Initial Tasks',
  ];

  static const _stepIcons = [
    Icons.person_outline,
    Icons.bedtime_outlined,
    Icons.work_outline,
    Icons.favorite_border,
    Icons.psychology_outlined,
    Icons.flag_outlined,
    Icons.notifications_outlined,
    Icons.task_alt,
  ];

  static const _stepColors = [
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF3B82F6),
    Color(0xFF14B8A6),
  ];

  @override
  void initState() {
    super.initState();
    _headerAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _headerFade = CurvedAnimation(parent: _headerAnim, curve: Curves.easeOut);
    _headerAnim.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _taskNameCtrl.dispose();
    _headerAnim.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _headerAnim.reset();
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic);
      _headerAnim.forward();
    } else {
      _finishOnboarding();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic);
    }
  }

  Future<void> _finishOnboarding() async {
    final planner = Provider.of<PlannerProvider>(context, listen: false);
    await planner.saveOnboarding(_tempSettings);

    if (!mounted) return;
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    for (final t in _tempTasks) {
      await taskProvider.addTask(t);
    }

    await planner.generateSchedule(taskProvider.tasks);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const PlannerDashboardScreen()),
    );
  }

  Future<void> _addCustomGoal() async {
    final goal = await showCustomGoalDialog(context);
    if (goal == null || !mounted) return;
    if (_tempSettings.goals.any(
      (existing) => existing.toLowerCase() == goal.toLowerCase(),
    )) {
      return;
    }
    setState(() => _tempSettings.goals = [..._tempSettings.goals, goal]);
  }

  Future<void> _selectTime(String title, Function(String) onPicked) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) {
      final hourStr = picked.hour.toString().padLeft(2, '0');
      final minStr = picked.minute.toString().padLeft(2, '0');
      setState(() => onPicked("$hourStr:$minStr"));
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _stepColors[_currentStep];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(color),
            _buildStepIndicator(color),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentStep = i),
                children: [
                  _buildStepAboutYou(),
                  _buildStepDailyRoutine(),
                  _buildStepWorkTravel(),
                  _buildStepHealthLifestyle(),
                  _buildStepProductivity(),
                  _buildStepGoals(),
                  _buildStepReminders(),
                  _buildStepTasks(),
                ],
              ),
            ),
            _buildNavigationFooter(color),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color color) {
    return FadeTransition(
      opacity: _headerFade,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_stepIcons[_currentStep], color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Step ${_currentStep + 1} of $_totalSteps',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 12),
                      ),
                      Text(
                        _stepTitles[_currentStep],
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _nextStep,
                  child: Text(
                    _currentStep == _totalSteps - 1 ? 'Finish' : 'Skip step',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator(Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: List.generate(_totalSteps, (i) {
          final isActive = i == _currentStep;
          final isDone = i < _currentStep;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              height: 4,
              decoration: BoxDecoration(
                color: isDone
                    ? color
                    : isActive
                        ? color.withValues(alpha: 0.7)
                        : Colors.grey.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNavigationFooter(Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border:
            Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.08))),
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            OutlinedButton(
              onPressed: _prevStep,
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                side: BorderSide(color: color.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(Icons.arrow_back, size: 16, color: color),
                  const SizedBox(width: 6),
                  Text('Back', style: TextStyle(color: color)),
                ],
              ),
            ),
          const Spacer(),
          FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Row(
              children: [
                Text(
                  _currentStep == _totalSteps - 1
                      ? 'Generate Schedule ✨'
                      : 'Continue',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Icon(
                  _currentStep == _totalSteps - 1
                      ? Icons.auto_awesome
                      : Icons.arrow_forward,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── STEP 1: About You ────────────────────────────────────────────────────
  Widget _buildStepAboutYou() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'Tell us a bit about yourself so we can personalise your AI coach.'),
          const SizedBox(height: 24),
          _buildInputField(
              'Your Name / Nickname', Icons.person, _tempSettings.nickname,
              (v) {
            setState(() => _tempSettings.nickname = v);
          }),
          const SizedBox(height: 16),
          _buildInputField('Occupation / Field of Study', Icons.work_outline,
              _tempSettings.occupation, (v) {
            setState(() => _tempSettings.occupation = v);
          }),
          const SizedBox(height: 20),
          _buildLabel('I am a...'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _userTypeChip('Student 🎓', 'student', Icons.school),
              _userTypeChip(
                  'Working Professional 💼', 'professional', Icons.work),
              _userTypeChip('Freelancer 🚀', 'freelancer', Icons.laptop),
              _userTypeChip('Other', 'other', Icons.person),
            ],
          ),
          const SizedBox(height: 24),
          _buildLabel('Time Zone'),
          DropdownButtonFormField<String>(
            initialValue: const [
              'Asia/Kolkata',
              'UTC',
              'America/New_York',
              'America/Los_Angeles',
              'Europe/London',
              'Europe/Paris',
              'Asia/Tokyo',
              'Australia/Sydney',
            ].contains(_tempSettings.timezoneStr)
                ? _tempSettings.timezoneStr
                : 'Asia/Kolkata',
            decoration: _inputDecoration('Time Zone', Icons.public),
            items: [
              'Asia/Kolkata',
              'UTC',
              'America/New_York',
              'America/Los_Angeles',
              'Europe/London',
              'Europe/Paris',
              'Asia/Tokyo',
              'Australia/Sydney'
            ]
                .map((tz) => DropdownMenuItem(value: tz, child: Text(tz)))
                .toList(),
            onChanged: (v) => setState(() => _tempSettings.timezoneStr = v!),
          ),
        ],
      ),
    );
  }

  Widget _userTypeChip(String label, String value, IconData icon) {
    final isSelected = _tempSettings.userType == value;
    final color = _stepColors[0];
    return GestureDetector(
      onTap: () => setState(() => _tempSettings.userType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.grey.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? color : Colors.grey.withValues(alpha: 0.15),
              width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? color : Colors.grey),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? color : null)),
          ],
        ),
      ),
    );
  }

  // ── STEP 2: Daily Routine ────────────────────────────────────────────────
  Widget _buildStepDailyRoutine() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'Your core daily schedule helps AI model your available time accurately.'),
          const SizedBox(height: 24),
          _buildTimeTile('Wake Up Time ☀️', _tempSettings.wakeUpTime,
              (v) => _tempSettings.wakeUpTime = v),
          _buildTimeTile('Sleep Time 🌙', _tempSettings.sleepTime,
              (v) => _tempSettings.sleepTime = v),
          const SizedBox(height: 20),
          _buildLabel('Working Days'),
          const SizedBox(height: 10),
          _buildWorkingDaysPicker(),
        ],
      ),
    );
  }

  Widget _buildWorkingDaysPicker() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final color = _stepColors[1];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final dayNum = i + 1;
        final isSelected = _tempSettings.workingDays.contains(dayNum);
        return GestureDetector(
          onTap: () {
            setState(() {
              final updated = List<int>.from(_tempSettings.workingDays);
              if (isSelected) {
                updated.remove(dayNum);
              } else {
                updated.add(dayNum);
              }
              _tempSettings.workingDays = updated;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 50,
            decoration: BoxDecoration(
              color: isSelected ? color : Colors.grey.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color:
                      isSelected ? color : Colors.grey.withValues(alpha: 0.15)),
            ),
            child: Center(
              child: Text(
                days[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.grey,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStepWorkTravel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'AI uses your work schedule and commute to create conflict-free time blocks.'),
          const SizedBox(height: 24),
          _buildTimeTile('Leave for Work/College 🚌', _tempSettings.leaveTime,
              (v) => _tempSettings.leaveTime = v),
          _buildTimeTile('Return Home 🏠', _tempSettings.returnTime,
              (v) => _tempSettings.returnTime = v),
          const SizedBox(height: 20),
          _buildDropdownTile(
              'Work Mode',
              _tempSettings.workMode,
              ['Office', 'Home', 'Hybrid', 'College'],
              (v) => setState(() => _tempSettings.workMode = v!)),
          const SizedBox(height: 20),
          _buildSlider(
              'Commute Duration', _tempSettings.commuteMinutes, 0, 120, 12,
              (v) {
            setState(() => _tempSettings.commuteMinutes = v);
          }),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Work / Study on Weekends?',
                style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('AI will schedule sessions on Sat & Sun'),
            value: _tempSettings.workOnWeekends,
            onChanged: (v) => setState(() => _tempSettings.workOnWeekends = v),
          ),
        ],
      ),
    );
  }

  // ── STEP 4: Health & Lifestyle ───────────────────────────────────────────
  Widget _buildStepHealthLifestyle() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'AI builds in meals, exercise, and recovery times to keep you balanced.'),
          const SizedBox(height: 24),
          _buildSlider(
              'Breakfast Duration 🍳',
              _tempSettings.breakfastMinutes,
              0,
              60,
              6,
              (v) => setState(() => _tempSettings.breakfastMinutes = v)),
          _buildSlider('Lunch Duration 🍱', _tempSettings.lunchMinutes, 0, 90,
              9, (v) => setState(() => _tempSettings.lunchMinutes = v)),
          _buildSlider('Dinner Duration 🍽️', _tempSettings.dinnerMinutes, 0,
              90, 9, (v) => setState(() => _tempSettings.dinnerMinutes = v)),
          const Divider(height: 32),
          _buildSlider('Bath Time 🚿', _tempSettings.bathMinutes, 0, 60, 6,
              (v) => setState(() => _tempSettings.bathMinutes = v)),
          _buildSlider('Getting Ready 👔', _tempSettings.readyMinutes, 0, 60, 6,
              (v) => setState(() => _tempSettings.readyMinutes = v)),
          const Divider(height: 32),
          _buildSlider('Exercise 💪', _tempSettings.exerciseMinutes, 0, 120, 12,
              (v) => setState(() => _tempSettings.exerciseMinutes = v)),
          _buildSlider('Meditation 🧘', _tempSettings.meditationMinutes, 0, 60,
              6, (v) => setState(() => _tempSettings.meditationMinutes = v)),
          _buildSlider('Reading 📖', _tempSettings.readingMinutes, 0, 120, 12,
              (v) => setState(() => _tempSettings.readingMinutes = v)),
          _buildSlider(
              'Family Time ❤️',
              _tempSettings.familyTimeMinutes,
              0,
              120,
              12,
              (v) => setState(() => _tempSettings.familyTimeMinutes = v)),
        ],
      ),
    );
  }

  // ── STEP 5: Productivity Blueprint ──────────────────────────────────────
  Widget _buildStepProductivity() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'Align focus sessions with your peak biology to double cognitive efficiency.'),
          const SizedBox(height: 24),
          _buildLabel('When are you most productive?'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _peakChip('Morning 🌅', 'Morning'),
              _peakChip('Afternoon ☀️', 'Afternoon'),
              _peakChip('Evening 🌆', 'Evening'),
              _peakChip('Night 🌙', 'Night'),
            ],
          ),
          const SizedBox(height: 24),
          _buildSlider(
              'Focus Session Duration',
              _tempSettings.focusDuration,
              15,
              120,
              7,
              (v) => setState(() => _tempSettings.focusDuration = v),
              unit: 'min'),
          _buildSlider('Break Duration', _tempSettings.breakDuration, 5, 30, 5,
              (v) => setState(() => _tempSettings.breakDuration = v),
              unit: 'min'),
        ],
      ),
    );
  }

  Widget _peakChip(String label, String value) {
    final isSelected = _tempSettings.peakProductivity == value;
    final color = _stepColors[4];
    return GestureDetector(
      onTap: () => setState(() => _tempSettings.peakProductivity = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.grey.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? color : Colors.grey.withValues(alpha: 0.15),
              width: 1.5),
        ),
        child: Text(label,
            style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : null)),
      ),
    );
  }

  // ── STEP 6: Personal Goals ───────────────────────────────────────────────
  Widget _buildStepGoals() {
    const goals = [
      'Learn Programming',
      'Prepare for Exams',
      'Gym',
      'Weight Loss',
      'Gain Muscle',
      'Reading',
      'Meditation',
      'Learn AI',
      'Improve Coding',
      'Reduce Screen Time',
      'Improve Sleep',
      'Personal Projects',
      'Other',
    ];
    const standardGoals = {
      'Learn Programming',
      'Prepare for Exams',
      'Gym',
      'Weight Loss',
      'Gain Muscle',
      'Reading',
      'Meditation',
      'Learn AI',
      'Improve Coding',
      'Reduce Screen Time',
      'Improve Sleep',
      'Personal Projects',
    };
    final customGoals = _tempSettings.goals
        .where((goal) => !standardGoals.contains(goal))
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
            'Select your targets. AI will schedule sessions for these goals.',
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: goals.map((goal) {
              if (goal == 'Other') {
                return ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Other'),
                  onPressed: _addCustomGoal,
                );
              }
              final selected = _tempSettings.goals.contains(goal);
              final color = _stepColors[5];
              return FilterChip(
                label: Text(goal),
                selected: selected,
                selectedColor: color.withValues(alpha: 0.15),
                onSelected: (value) => setState(() {
                  final updated = List<String>.from(_tempSettings.goals);
                  if (value) {
                    updated.add(goal);
                  } else {
                    updated.remove(goal);
                  }
                  _tempSettings.goals = updated;
                }),
              );
            }).toList(),
          ),
          if (customGoals.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: customGoals
                  .map(
                    (goal) => InputChip(
                      label: Text(goal),
                      selected: true,
                      onDeleted: () => setState(
                        () => _tempSettings.goals.remove(goal),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (_tempSettings.goals.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _stepColors[5].withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: _stepColors[5], size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'AI will schedule ${_tempSettings.goals.length} goal sessions in your free time.',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepReminders() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'Enable smart coaching reminders to keep you on track throughout the day.'),
          const SizedBox(height: 24),
          _buildReminderToggle(
              '💧 Hydration Reminders',
              'Drink water every 2 hours',
              _tempSettings.remindWater,
              (v) => setState(() => _tempSettings.remindWater = v)),
          _buildReminderToggle(
              '🧘 Stretching Breaks',
              'Stretch every 90 minutes of work',
              _tempSettings.remindStretching,
              (v) => setState(() => _tempSettings.remindStretching = v)),
          _buildReminderToggle(
              '💪 Exercise Reminder',
              'Remind you when workout is scheduled',
              _tempSettings.remindExercise,
              (v) => setState(() => _tempSettings.remindExercise = v)),
          _buildReminderToggle(
              '🌙 Sleep Reminder',
              '15 minutes before bedtime',
              _tempSettings.remindSleep,
              (v) => setState(() => _tempSettings.remindSleep = v)),
          _buildReminderToggle(
              '💊 Medication Reminder',
              'Daily medication schedule reminders',
              _tempSettings.remindMedication,
              (v) => setState(() => _tempSettings.remindMedication = v)),
        ],
      ),
    );
  }

  Widget _buildReminderToggle(
      String title, String subtitle, bool value, Function(bool) onChanged) {
    final color = _stepColors[6];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: value
            ? color.withValues(alpha: 0.08)
            : Colors.grey.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: value
                ? color.withValues(alpha: 0.2)
                : Colors.grey.withValues(alpha: 0.1)),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        value: value,
        activeThumbColor: color,
        onChanged: onChanged,
      ),
    );
  }

  // ── STEP 8: Initial Tasks ────────────────────────────────────────────────
  Widget _buildStepTasks() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSubtitle(
              'Add tasks you want AI to schedule today. You can always add more later.'),
          const SizedBox(height: 16),
          _buildTaskInputCard(),
          const SizedBox(height: 20),
          if (_tempTasks.isEmpty)
            Center(
              child: Column(
                children: [
                  Icon(Icons.task_alt,
                      size: 48, color: Colors.grey.withValues(alpha: 0.3)),
                  const SizedBox(height: 8),
                  Text('No tasks added yet',
                      style: TextStyle(color: Colors.grey.shade500)),
                ],
              ),
            )
          else ...[
            Text(
                '${_tempTasks.length} Task${_tempTasks.length > 1 ? 's' : ''} Added',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ..._tempTasks.map((t) => _buildTaskTile(t)),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskInputCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.withValues(alpha: 0.1))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _taskNameCtrl,
              decoration: _inputDecoration('Task Title', Icons.title),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                  initialValue: _taskPriority,
                  decoration: _inputDecoration('Priority', Icons.flag),
                  items: ['Low', 'Medium', 'High']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _taskPriority = v!),
                )),
                const SizedBox(width: 10),
                Expanded(
                    child: DropdownButtonFormField<String>(
                  initialValue: _taskCategory,
                  decoration: _inputDecoration('Category', Icons.category),
                  items: [
                    'Study',
                    'Work',
                    'Health',
                    'Fitness',
                    'Personal',
                    'Shopping',
                    'Finance',
                    'Home'
                  ]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _taskCategory = v!),
                )),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: DropdownButtonFormField<int>(
                  initialValue: _taskDuration,
                  decoration: _inputDecoration('Duration', Icons.timer),
                  items: [15, 30, 45, 60, 90, 120]
                      .map((d) =>
                          DropdownMenuItem(value: d, child: Text('$d min')))
                      .toList(),
                  onChanged: (v) => setState(() => _taskDuration = v!),
                )),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                          context: context,
                          initialDate: _taskDeadline,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100));
                      if (picked != null)
                        setState(() => _taskDeadline = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 16),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(DateFormat('MMM d').format(_taskDeadline),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  if (_taskNameCtrl.text.isEmpty) return;
                  setState(() {
                    _tempTasks.add(Task(
                      id: const Uuid().v4(),
                      title: _taskNameCtrl.text,
                      dueDate: _taskDeadline,
                      priority: _taskPriority,
                      category: _taskCategory,
                      description: 'Est. $_taskDuration mins.',
                      createdAt: DateTime.now(),
                    ));
                    _taskNameCtrl.clear();
                  });
                },
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Add Task',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                style: FilledButton.styleFrom(
                  backgroundColor: _stepColors[7],
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskTile(Task t) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.withValues(alpha: 0.08))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _stepColors[7].withValues(alpha: 0.15),
          child: Icon(Icons.task_alt, color: _stepColors[7], size: 20),
        ),
        title: Text(t.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
            '${t.category} • ${t.priority} • Due ${DateFormat('MMM d').format(t.dueDate)}'),
        trailing: IconButton(
          icon: const Icon(Icons.close, color: Colors.redAccent, size: 20),
          onPressed: () => setState(() => _tempTasks.remove(t)),
        ),
      ),
    );
  }

  // ── Shared Helpers ────────────────────────────────────────────────────────

  Widget _buildSectionSubtitle(String text) {
    return Text(text,
        style:
            TextStyle(color: Colors.grey.shade500, fontSize: 13, height: 1.5));
  }

  Widget _buildLabel(String label) {
    return Text(label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14));
  }

  Widget _buildTimeTile(String label, String value, Function(String) onPicked) {
    final color = _stepColors[_currentStep];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.withValues(alpha: 0.1))),
        title: Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        trailing: GestureDetector(
          onTap: () => _selectTime(label, onPicked),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: color, fontSize: 15)),
          ),
        ),
        onTap: () => _selectTime(label, onPicked),
      ),
    );
  }

  Widget _buildDropdownTile(String label, String currentVal,
      List<String> options, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue:
              options.contains(currentVal) ? currentVal : options.first,
          items: options
              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
              .toList(),
          onChanged: onChanged,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
      ],
    );
  }

  Widget _buildSlider(String label, int currentVal, double min, double max,
      int divisions, Function(int) onChanged,
      {String unit = 'min'}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text('$currentVal $unit',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _stepColors[_currentStep],
                    fontSize: 13)),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: currentVal.toDouble().clamp(min, max),
          activeColor: _stepColors[
              _currentStep], // Slider activeColor is not yet deprecated
          onChanged: (v) => setState(() => onChanged(v.round())),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildInputField(String label, IconData icon, String initialValue,
      Function(String) onChanged) {
    return TextFormField(
      initialValue: initialValue,
      decoration: _inputDecoration(label, icon),
      onChanged: onChanged,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
