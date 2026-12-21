import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../providers/planner_provider.dart';
import '../helpers/ai_helper.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

class AddTaskScreen extends StatefulWidget {
  final Task? task;
  const AddTaskScreen({super.key, this.task});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late String _title;
  late String _description;
  late String _notes;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _priority;
  late String _category;
  late String _reminderType;
  late bool _hasReminder;
  String _aiSuggestion = '';
  bool _isSaving = false;

  late AnimationController _animController;
  late Animation<double> _fadeIn;

  static const _categories = [
    'General',
    'Work',
    'Personal',
    'Study',
    'Shopping',
    'Fitness',
    'Health',
    'Finance',
    'Travel',
    'Home',
  ];

  static const _reminderTypes = [
    'none',
    'one-time',
    'daily',
    'weekly',
    'monthly',
    'birthday',
    'anniversary',
  ];

  static const _reminderLabels = {
    'none': 'No Reminder',
    'one-time': 'One-Time',
    'daily': 'Daily',
    'weekly': 'Weekly',
    'monthly': 'Monthly',
    'birthday': 'Birthday',
    'anniversary': 'Anniversary',
  };

  static const _reminderIcons = {
    'none': Icons.notifications_off_outlined,
    'one-time': Icons.alarm,
    'daily': Icons.today,
    'weekly': Icons.view_week_outlined,
    'monthly': Icons.calendar_month_outlined,
    'birthday': Icons.cake_outlined,
    'anniversary': Icons.celebration_outlined,
  };

  @override
  void initState() {
    super.initState();
    _title = widget.task?.title ?? '';
    _description = widget.task?.description ?? '';
    _notes = widget.task?.notes ?? '';
    _selectedDate =
        widget.task?.dueDate ?? DateTime.now().add(const Duration(days: 1));
    _selectedTime = TimeOfDay.fromDateTime(_selectedDate);
    final rawPriority = widget.task?.priority ?? 'Medium';
    _priority = const ['High', 'Medium', 'Low'].contains(rawPriority)
        ? rawPriority
        : 'High';
    final rawCategory = widget.task?.category ?? 'General';
    _category = _categories.contains(rawCategory) ? rawCategory : 'General';
    _reminderType = widget.task?.reminderType ?? 'one-time';
    _hasReminder = widget.task?.hasReminder ?? true;

    _animController = AnimationController(
        duration: const Duration(milliseconds: 400), vsync: this);
    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _runAI() {
    if (_title.isEmpty) return;
    final suggested = AIHelper.suggestPriority(_title, _description);
    setState(() {
      _priority = suggested;
      _aiSuggestion = 'AI suggests $suggested priority';
    });
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final earliest = DateTime(2000);
    final initial = _selectedDate.isBefore(earliest) ? today : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _saveTask() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() => _isSaving = true);

      try {
        String? saveMessage;
        final finalDateTime = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          _selectedTime.hour,
          _selectedTime.minute,
        );

        final task = Task(
          id: widget.task?.id ?? const Uuid().v4(),
          title: _title.trim(),
          description: _description,
          notes: _notes,
          dueDate: finalDateTime,
          priority: _priority,
          category: _category,
          createdAt: widget.task?.createdAt ?? DateTime.now(),
          isCompleted: widget.task?.isCompleted ?? false,
          reminderType: _hasReminder ? _reminderType : 'none',
          hasReminder: _hasReminder && _reminderType != 'none',
        );

        final provider = Provider.of<TaskProvider>(context, listen: false);
        final plannerProvider = context.read<PlannerProvider>();
        // Request browser permission directly from the Save button gesture.
        // The web app can still keep an in-tab reminder if permission is denied.
        if (task.hasReminder) {
          await NotificationService().ensureReminderPermissions();
        }
        await Future.delayed(const Duration(milliseconds: 200));

        bool remindersScheduled;
        if (widget.task == null) {
          remindersScheduled = await provider.addTask(task);
        } else {
          remindersScheduled = await provider.updateTask(task);
        }
        if (!remindersScheduled && task.hasReminder && mounted) {
          saveMessage =
              'Task saved, but its reminder could not be scheduled. Check that notifications are allowed for Smart Task Manager in your device or browser settings.';
        } else if (task.hasReminder && mounted) {
          final reminderTimes = NotificationService.reminderTimes(
            task.dueDate,
            DateTime.now(),
          );
          final message = reminderTimes.isEmpty
              ? 'Task saved. Its due time has passed, so no reminder was scheduled.'
              : 'Reminder scheduled for ${reminderTimes.map((time) => DateFormat('h:mm a').format(time)).join(' and ')}${kIsWeb ? '. Keep this browser tab open. Allow browser notifications for alerts when it is in the background.' : '.'}';
          saveMessage = message;
        }
        if (StorageService().readOrDefault('ai_autoSchedule', true) &&
            plannerProvider.isOnboarded) {
          unawaited(plannerProvider.generateSchedule(provider.tasks));
        }
        if (mounted) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.pop(context);
          if (saveMessage != null) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(saveMessage),
                  duration: const Duration(seconds: 8),
                ),
              );
          }
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'New Task' : 'Edit Task'),
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _saveTask,
            icon: _isSaving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: primary))
                : const Icon(Icons.check),
            label: Text(
              _isSaving ? 'Saving…' : 'Save',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeIn,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Title ──────────────────────────────────────────
                TextFormField(
                  initialValue: _title,
                  decoration: InputDecoration(
                    labelText: 'Task Title *',
                    hintText: 'What needs to be done?',
                    prefixIcon: Icon(Icons.title, color: primary),
                  ),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  validator: (val) =>
                      val!.trim().isEmpty ? 'Please enter a title' : null,
                  onChanged: (val) {
                    _title = val;
                    if (StorageService()
                        .readOrDefault('ai_autoPrioritize', true)) {
                      _runAI();
                    }
                  },
                  onSaved: (val) => _title = val!.trim(),
                ),

                // ── AI Suggestion banner ──────────────────────────
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 16, color: primary),
                        const SizedBox(width: 8),
                        Text(_aiSuggestion,
                            style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    ),
                  ),
                  crossFadeState: _aiSuggestion.isEmpty
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  duration: const Duration(milliseconds: 300),
                ),

                const SizedBox(height: 16),

                // ── Description ──────────────────────────────────
                TextFormField(
                  initialValue: _description,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    hintText: 'Add more details…',
                    prefixIcon:
                        Icon(Icons.description_outlined, color: primary),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 3,
                  onChanged: (val) => _description = val,
                  onSaved: (val) => _description = val ?? '',
                ),

                const SizedBox(height: 16),

                // ── Notes ────────────────────────────────────────
                TextFormField(
                  initialValue: _notes,
                  decoration: InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Private notes for this task…',
                    prefixIcon: Icon(Icons.note_outlined, color: primary),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 2,
                  onChanged: (val) => _notes = val,
                  onSaved: (val) => _notes = val ?? '',
                ),

                const SizedBox(height: 16),

                // ── Date & Time ──────────────────────────────────
                Card(
                  margin: EdgeInsets.zero,
                  child: Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          leading: Icon(Icons.calendar_month,
                              color: primary, size: 20),
                          title: Text('Date', style: TextStyle(fontSize: 12)),
                          subtitle: Text(
                            DateFormat('MMM dd, yyyy').format(_selectedDate),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          onTap: _selectDate,
                        ),
                      ),
                      Container(
                          width: 1,
                          height: 48,
                          color: Colors.grey.withValues(alpha: 0.2)),
                      Expanded(
                        child: ListTile(
                          leading:
                              Icon(Icons.access_time, color: primary, size: 20),
                          title: Text('Time', style: TextStyle(fontSize: 12)),
                          subtitle: Text(
                            _selectedTime.format(context),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          onTap: _selectTime,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Priority ─────────────────────────────────────
                _sectionLabel(context, 'Priority'),
                const SizedBox(height: 8),
                Row(
                  children: ['High', 'Medium', 'Low']
                      .map((p) => _priorityChip(p, primary))
                      .toList(),
                ),

                const SizedBox(height: 16),

                // ── Category ─────────────────────────────────────
                _sectionLabel(context, 'Category'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _category,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.category_outlined, color: primary),
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(
                          value: c, child: Text(c, style: TextStyle())))
                      .toList(),
                  onChanged: (val) => setState(() => _category = val!),
                ),

                const SizedBox(height: 20),

                // ── Reminder ─────────────────────────────────────
                _sectionLabel(context, 'Reminder'),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.alarm_outlined,
                                color: primary, size: 18),
                            const SizedBox(width: 8),
                            Text('Enable Reminder',
                                style: TextStyle(fontWeight: FontWeight.w500)),
                            const Spacer(),
                            Switch(
                              value: _hasReminder,
                              onChanged: (val) => setState(() {
                                _hasReminder = val;
                                if (val && _reminderType == 'none') {
                                  _reminderType = 'one-time';
                                }
                              }),
                            ),
                          ],
                        ),
                        if (_hasReminder)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'We’ll remind you 15 minutes before and at the due time.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        if (_hasReminder) ...[
                          const Divider(),
                          _sectionLabel(context, 'Repeat'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _reminderTypes
                                .where((t) => t != 'none')
                                .map((type) {
                              final selected = _reminderType == type;
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _reminderType = type),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? primary.withValues(alpha: 0.15)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: selected
                                          ? primary
                                          : Colors.grey.withValues(alpha: 0.3),
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _reminderIcons[type] ?? Icons.alarm,
                                        size: 14,
                                        color: selected ? primary : Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _reminderLabels[type] ?? type,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: selected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color:
                                              selected ? primary : Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // ── Save Button ──────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveTask,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Icon(widget.task == null
                            ? Icons.add_task
                            : Icons.save_outlined),
                    label: Text(
                      _isSaving
                          ? 'Saving…'
                          : widget.task == null
                              ? 'Create Task'
                              : 'Update Task',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _priorityChip(String priority, Color primary) {
    final selected = _priority == priority;
    final colors = {
      'High': Colors.red,
      'Medium': Colors.orange,
      'Low': Colors.green,
    };
    final color = colors[priority] ?? primary;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _priority = priority),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color:
                selected ? color.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.grey.withValues(alpha: 0.3),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                priority == 'High'
                    ? Icons.keyboard_double_arrow_up
                    : priority == 'Medium'
                        ? Icons.remove
                        : Icons.keyboard_double_arrow_down,
                color: selected ? color : Colors.grey,
                size: 18,
              ),
              const SizedBox(height: 4),
              Text(
                priority,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? color : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 13,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
