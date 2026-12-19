Future<bool> showBrowserNotification(String title, String body) async => false;
Future<bool> requestBrowserNotificationPermission() async => false;
Future<void> speakBrowserNotification(
  String body, {
  double rate = 1,
  double pitch = 1,
  double volume = 1,
  String gender = 'system',
}) async {}
