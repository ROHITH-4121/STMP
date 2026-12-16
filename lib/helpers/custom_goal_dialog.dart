import 'package:flutter/material.dart';

Future<String?> showCustomGoalDialog(BuildContext context) async {
  final controller = TextEditingController();
  final goal = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Add a personal goal'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 80,
        decoration: const InputDecoration(
          labelText: 'What is your goal?',
          hintText: 'For example, practice guitar',
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) {
            Navigator.pop(dialogContext, value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = controller.text.trim();
            if (value.isNotEmpty) Navigator.pop(dialogContext, value);
          },
          child: const Text('Add goal'),
        ),
      ],
    ),
  );
  controller.dispose();
  final normalized = goal?.trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}
