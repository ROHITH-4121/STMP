import 'dart:html' as html;

Future<bool> showBrowserNotification(String title, String body) async {
  if (html.Notification.permission != 'granted') return false;
  html.Notification(title, body: body);
  return true;
}

Future<bool> requestBrowserNotificationPermission() async =>
    await html.Notification.requestPermission() == 'granted';

Future<void> speakBrowserNotification(String body) async {
  final synthesis = html.window.speechSynthesis;
  if (synthesis == null) return;
  synthesis.cancel();
  synthesis.speak(html.SpeechSynthesisUtterance(body));
}
