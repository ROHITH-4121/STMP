import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../screens/add_task_screen.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final bool gridLayout;

  const TaskCard({super.key, required this.task, this.gridLayout = false});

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
        horizontal: gridLayout ? 0 : 16,
        vertical: gridLayout ? 0 : (compact ? 4 : 8),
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
          padding: EdgeInsets.all(gridLayout ? 12 : (compact ? 12.0 : 16.0)),
          child: gridLayout
              ? _buildGridContent(
                  context, themeProvider, primary, priorityColor, isDark)
              : Row(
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
                            final taskProvider = Provider.of<TaskProvider>(
                                context,
                                listen: false);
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
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: task.isCompleted
                                        ? Colors.grey
                                        : (isDark
                                            ? Colors.white
                                            : const Color(0xFF1E293B)),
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
                                      color:
                                          priorityColor.withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  task.priority,
                                  style: TextStyle(
                                    color: priorityColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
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
                              style: TextStyle(
                                fontSize: 12,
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
                                    style: TextStyle(
                                      fontSize: 11,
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
                                  style: TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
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
                                    DateFormat('MMM d, h:mm a')
                                        .format(task.dueDate),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),

                              // Reminder badge if enabled
                              if (task.hasReminder &&
                                  task.reminderType != 'none')
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.alarm,
                                        size: 12, color: Colors.amber),
                                    const SizedBox(width: 2),
                                    Text(
                                      task.reminderType,
                                      style: TextStyle(
                                        fontSize: 10,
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
                          icon: Icon(Icons.edit_outlined,
                              color: primary, size: 20),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      AddTaskScreen(task: task)),
                            );
                          },
                        ),
                        const SizedBox(height: 4),
                        IconButton(
                          tooltip: 'Delete task',
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent, size: 20),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          onPressed: () {
                            final taskProvider = Provider.of<TaskProvider>(
                                context,
                                listen: false);
                            final deletedTask = task;
                            taskProvider.deleteTask(deletedTask);
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Task "${deletedTask.title}" deleted'),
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

  Widget _buildGridContent(
    BuildContext context,
    ThemeProvider themeProvider,
    Color primary,
    Color priorityColor,
    bool isDark,
  ) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final compact = themeProvider.compactMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: Checkbox(
                value: task.isCompleted,
                activeColor: primary,
                onChanged: (_) => _toggleTask(context, taskProvider),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: priorityColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                task.priority,
                style: TextStyle(
                  color: priorityColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 4 : 7),
        Text(
          task.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted
                ? Colors.grey
                : (isDark ? Colors.white : const Color(0xFF1E293B)),
          ),
        ),
        if (task.description.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            task.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
        const Spacer(),
        Text(
          task.category,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: primary,
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 11, color: Colors.grey),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                DateFormat('MMM d, h:mm a').format(task.dueDate),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ),
            IconButton(
              tooltip: 'Edit task',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.edit_outlined, color: primary, size: 18),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddTaskScreen(task: task)),
              ),
            ),
            IconButton(
              tooltip: 'Delete task',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.delete_outline,
                  color: Colors.redAccent, size: 18),
              onPressed: () => _deleteTask(context, taskProvider),
            ),
          ],
        ),
      ],
    );
  }

  void _toggleTask(BuildContext context, TaskProvider taskProvider) {
    final wasCompleted = task.isCompleted;
    taskProvider.toggleTaskStatus(task);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(wasCompleted ? 'Task marked as active' : 'Task completed ✓'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.amberAccent,
          onPressed: () => taskProvider.toggleTaskStatus(task),
        ),
      ),
    );
  }

  void _deleteTask(BuildContext context, TaskProvider taskProvider) {
    taskProvider.deleteTask(task);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Task "${task.title}" deleted'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.amberAccent,
          onPressed: () => taskProvider.restoreTask(task),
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
