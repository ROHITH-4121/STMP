import '../models/task_model.dart';
import '../ai/ai_service.dart';

/// Legacy helper redirecting to the new modular [AIService].
///
/// Maintained for backwards compatibility with existing UI screens.
class AIHelper {
  static String suggestPriority(String title, String description) {
    return AIService().suggestPriority(title, description);
  }

  static DateTime suggestDeadline(String title) {
    return AIService().suggestDeadline(title);
  }

  static String getSmartSuggestion(List<Task> tasks) {
    return AIService().getSmartSuggestion(tasks);
  }
}
