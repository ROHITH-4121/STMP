import 'package:flutter_test/flutter_test.dart';
import 'package:smart_task_manager_pro/services/notification_service.dart';

void main() {
  group('task reminder times', () {
    test('schedules fifteen minutes before and at noon due time', () {
      final due = DateTime(2026, 12, 20, 12);
      final times = NotificationService.reminderTimes(
        due,
        DateTime(2026, 12, 20, 10),
      );

      expect(times, [DateTime(2026, 12, 20, 11, 45), due]);
    });

    test(
        'does not schedule the early reminder if less than fifteen minutes remain',
        () {
      final due = DateTime(2026, 12, 20, 12);
      final times = NotificationService.reminderTimes(
        due,
        DateTime(2026, 12, 20, 11, 50),
      );

      expect(times, [due]);
    });

    test('does not schedule reminders for past due times', () {
      final times = NotificationService.reminderTimes(
        DateTime(2026, 12, 20, 12),
        DateTime(2026, 12, 20, 12, 1),
      );

      expect(times, isEmpty);
    });
  });
}
