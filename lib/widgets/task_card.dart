import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../screens/add_task_screen.dart';

class TaskCard extends StatelessWidget {
  final Task task;

  const TaskCard({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;
    final priorityColor = _getPriorityColor(task.priority);
    final compact = themeProvider.compactMode;

    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: compact ? 4 : 8,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(themeProvider.cornerRadius),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddTaskScreen(task: task)),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(compact ? 12.0 : 16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Checkbox on the left with custom styling
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Transform.scale(
                  scale: 1.1,
                  child: Checkbox(
                    value: task.isCompleted,
                    activeColor: primary,
                    onChanged: (val) {
                      final taskProvider =
                          Provider.of<TaskProvider>(context, listen: false);
                      final wasCompleted = task.isCompleted;
                      taskProvider.toggleTaskStatus(task);
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            wasCompleted
                                ? 'Task marked as active'
                                : 'Task completed ✓',
                          ),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 4),
                          action: SnackBarAction(
                            label: 'UNDO',
                            textColor: Colors.amberAccent,
                            onPressed: () {
                              taskProvider.toggleTaskStatus(task);
                            },
                          ),
                        ),
                      );
                    },
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Task Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: GoogleFonts.inter(
                              fontSize: 16 * themeProvider.fontSize,
                              fontWeight: FontWeight.bold,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isCompleted
                                  ? Colors.grey
                                  : (isDark ? Colors.white : const Color(0xFF1E293B)),
                            ),
                          ),
                        ),
                        // Priority Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: priorityColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: priorityColor.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            task.priority,
                            style: GoogleFonts.inter(
                              color: priorityColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11 * themeProvider.fontSize,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12 * themeProvider.fontSize,
                          color: Colors.grey,
                        ),
                      ),
                    ],

                    if (task.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.sticky_note_2_outlined,
                              size: 13, color: primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              task.notes,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11 * themeProvider.fontSize,
                                fontStyle: FontStyle.italic,
                                color: primary.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 10),

                    // Date & Category Tags
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Category tag
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            task.category,
                            style: GoogleFonts.inter(
                              color: primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 11 * themeProvider.fontSize,
                            ),
                          ),
                        ),

                        // Due Date
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 12, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('MMM d, h:mm a').format(task.dueDate),
                              style: GoogleFonts.inter(
                                fontSize: 11 * themeProvider.fontSize,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),

                        // Reminder badge if enabled
                        if (task.hasReminder && task.reminderType != 'none')
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.alarm, size: 12, color: Colors.amber),
                              const SizedBox(width: 2),
                              Text(
                                task.reminderType,
                                style: GoogleFonts.inter(
                                  fontSize: 10 * themeProvider.fontSize,
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Actions (Edit & Delete)
              Column(
                children: [
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: primary, size: 20),
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => AddTaskScreen(task: task)),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.redAccent, size: 20),
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    onPressed: () {
                      final taskProvider =
                          Provider.of<TaskProvider>(context, listen: false);
                      final deletedTask = task;
                      taskProvider.deleteTask(deletedTask);
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Task "${deletedTask.title}" deleted'),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 4),
                          action: SnackBarAction(
                            label: 'UNDO',
                            textColor: Colors.amberAccent,
                            onPressed: () {
                              taskProvider.restoreTask(deletedTask);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.redAccent;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }
}
