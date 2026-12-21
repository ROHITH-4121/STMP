import 'package:flutter_test/flutter_test.dart';
import 'package:smart_task_manager_pro/services/voice_service.dart';

void main() {
  group('voice gender fallback', () {
    test('female and male selections have different fallback pitches', () {
      expect(VoiceService.fallbackPitchForGender('female', 1.0), 1.2);
      expect(VoiceService.fallbackPitchForGender('male', 1.0), 0.8);
    });

    test('system selection preserves the pitch setting', () {
      expect(VoiceService.fallbackPitchForGender('system', 1.3), 1.3);
    });

    test('fallback pitch stays within the supported range', () {
      expect(VoiceService.fallbackPitchForGender('female', 2.0), 2.0);
      expect(VoiceService.fallbackPitchForGender('male', 0.5), 0.5);
    });
  });
}
