import 'dart:html' as html;

Future<bool> showBrowserNotification(String title, String body) async {
  try {
    if (html.Notification.permission != 'granted') return false;
    html.Notification(title, body: body);
    return true;
  } catch (_) {
    return false;
  }
}

Future<bool> requestBrowserNotificationPermission() async {
  try {
    return await html.Notification.requestPermission() == 'granted';
  } catch (_) {
    return false;
  }
}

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
    var voices = synthesis.getVoices();
    // Chrome often loads its voice list asynchronously after the first page
    // load. Retry once so the first preview can honor the selected gender.
    if (voices.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      voices = synthesis.getVoices();
    }
    final candidates = voices.where((voice) {
      final label = voice.name?.toLowerCase() ?? '';
      final isFemale = label.contains('female') ||
          label.contains('woman') ||
          label.contains('zira') ||
          label.contains('samantha') ||
          label.contains('ava') ||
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
          label.contains('davis') ||
          label.contains('ryan') ||
          label.contains('george') ||
          label.contains('daniel');
      return gender == 'female' ? isFemale : isMale;
    }).toList();
    var matchedGenderVoice = false;
    if (candidates.isNotEmpty) {
      utterance.voice = candidates.firstWhere(
        (voice) => voice.lang?.toLowerCase().startsWith('en') ?? false,
        orElse: () => candidates.first,
      );
      matchedGenderVoice = true;
    } else {
      // Voice catalogs frequently omit gender metadata. Still honor the
      // selection with a distinct pitch on the available English voice.
      final englishVoices = voices.where(
        (voice) => voice.lang?.toLowerCase().startsWith('en') ?? false,
      );
      if (englishVoices.isNotEmpty) utterance.voice = englishVoices.first;
    }
    if (!matchedGenderVoice) {
      final factor = gender == 'female' ? 1.2 : 0.8;
      utterance.pitch = (pitch * factor).clamp(0.5, 2.0);
    }
  }
  synthesis.speak(utterance);
}
