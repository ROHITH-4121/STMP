import 'dart:html' as html;

Future<bool> showBrowserNotification(String title, String body) async {
  if (html.Notification.permission != 'granted') return false;
  html.Notification(title, body: body);
  return true;
}

Future<bool> requestBrowserNotificationPermission() async =>
    await html.Notification.requestPermission() == 'granted';

Future<void> speakBrowserNotification(
  String body, {
  double rate = 1,
  double pitch = 1,
  double volume = 1,
  String gender = 'system',
}) async {
  final synthesis = html.window.speechSynthesis;
  if (synthesis == null) return;
  synthesis.cancel();
  final utterance = html.SpeechSynthesisUtterance(body)
    ..rate = rate.clamp(0.1, 10)
    ..pitch = pitch.clamp(0, 2)
    ..volume = volume.clamp(0, 1);
  if (gender != 'system') {
    final voices = synthesis.getVoices();
    final candidates = voices.where((voice) {
      final label = voice.name?.toLowerCase() ?? '';
      final isFemale = label.contains('female') ||
          label.contains('woman') ||
          label.contains('zira') ||
          label.contains('samantha') ||
          label.contains('aria') ||
          label.contains('jenny') ||
          label.contains('libby') ||
          label.contains('susan');
      final isMale = (label.contains('male') && !label.contains('female')) ||
          label.contains('man') ||
          label.contains('david') ||
          label.contains('alex') ||
          label.contains('guy') ||
          label.contains('mark') ||
          label.contains('ryan') ||
          label.contains('george') ||
          label.contains('daniel');
      return gender == 'female' ? isFemale : isMale;
    }).toList();
    if (candidates.isNotEmpty) {
      utterance.voice = candidates.firstWhere(
        (voice) => voice.lang?.toLowerCase().startsWith('en') ?? false,
        orElse: () => candidates.first,
      );
    }
  }
  synthesis.speak(utterance);
}
