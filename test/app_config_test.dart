import 'package:flutter_test/flutter_test.dart';
import 'package:smart_task_manager_pro/core/config/app_config.dart';

void main() {
  group('AppConfig.webApiBaseUrlForHost', () {
    test('uses localhost for a web page opened on localhost', () {
      expect(
        AppConfig.webApiBaseUrlForHost('localhost'),
        'http://localhost:8000/api/v1',
      );
      expect(
        AppConfig.webApiBaseUrlForHost('127.0.0.1'),
        'http://127.0.0.1:8000/api/v1',
      );
    });

    test('uses the page LAN address for private network web builds', () {
      expect(
        AppConfig.webApiBaseUrlForHost('10.129.80.99'),
        'http://10.129.80.99:8000/api/v1',
      );
      expect(
        AppConfig.webApiBaseUrlForHost('192.168.1.25'),
        'http://192.168.1.25:8000/api/v1',
      );
    });

    test('uses the public Render API on hosted web pages', () {
      expect(
        AppConfig.webApiBaseUrlForHost('example.github.io'),
        'https://smart-task-manager-api-preview.onrender.com/api/v1',
      );
    });

    test('rejects malformed private addresses', () {
      expect(
        AppConfig.webApiBaseUrlForHost('192.168.1.999'),
        'https://smart-task-manager-api-preview.onrender.com/api/v1',
      );
    });
  });
}
