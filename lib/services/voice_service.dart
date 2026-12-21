import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'storage_service.dart';
import 'browser_notification_stub.dart'
    if (dart.library.html) 'browser_notification_web.dart' as browser_voice;

/// Singleton voice service wrapping flutter_tts.
/// Reads settings from Hive 'settings' box on every speak call
/// so changes in Settings → Voice are reflected immediately.
///
/// NOTE: flutter_tts only supports Android & iOS.
/// On Windows/Linux/macOS desktop it is silently disabled.
class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  // flutter_tts doesn't work on Windows/Linux/macOS desktop
  final bool _isSupported = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  final StorageService _storage = StorageService();

  // ── Settings keys ─────────────────────────────────────────────────────
  static const String _keyEnabled = 'voice_enabled';
  static const String _keyGender = 'voice_gender'; // 'female', 'male', 'system'
  static const String _keyRate = 'voice_rate';
  static const String _keyPitch = 'voice_pitch';
  static const String _keyVolume = 'voice_volume';

  // ── Persisted settings getters ─────────────────────────────────────────
  bool get isEnabled => _storage.readOrDefault(_keyEnabled, true);
  String get gender => _storage.readOrDefault(_keyGender, 'system');
  double get rate => _storage.readOrDefault(_keyRate, 0.5);
  double get pitch => _storage.readOrDefault(_keyPitch, 1.0);
  double get volume => _storage.readOrDefault(_keyVolume, 0.8);

  /// Makes gender selection audible when the installed TTS engine does not
  /// expose voices labeled with a gender.
  static double fallbackPitchForGender(
      String selectedGender, double basePitch) {
    final adjusted = switch (selectedGender) {
      'female' => basePitch * 1.2,
      'male' => basePitch * 0.8,
      _ => basePitch,
    };
    return adjusted.clamp(0.5, 2.0).toDouble();
  }

  // ── Persisted settings setters ─────────────────────────────────────────
  Future<void> setEnabled(bool value) async =>
      await _storage.write(_keyEnabled, value);

  Future<void> setGender(String value) async =>
      await _storage.write(_keyGender, value);

  Future<void> setRate(double value) async =>
      await _storage.write(_keyRate, value.clamp(0.1, 2.0));

  Future<void> setPitch(double value) async =>
      await _storage.write(_keyPitch, value.clamp(0.5, 2.0));

  Future<void> setVolume(double value) async =>
      await _storage.write(_keyVolume, value.clamp(0.0, 1.0));

  // ── Initialization ─────────────────────────────────────────────────────
  Future<void> init() async {
    if (!_isSupported) return;
    if (_initialized) return;
    try {
      await _tts.setSharedInstance(true);
      await _tts.awaitSpeakCompletion(false);
      _initialized = true;
      debugPrint('[VoiceService] Initialized successfully.');
    } catch (e) {
      debugPrint('[VoiceService] Init error: $e');
    }
  }

  // ── Apply current settings to TTS engine ──────────────────────────────
  Future<void> _applySettings() async {
    if (!_isSupported) return;
    try {
      await _tts.setSpeechRate(rate);
      await _tts.setVolume(volume);
      await _tts.setLanguage('en-US');

      final voices = await _tts.getVoices as List?;
      Map<String, String>? selectedVoice;
      var matchedGenderVoice = false;
      final defaultVoice = await _tts.getDefaultVoice;
      if (voices != null && voices.isNotEmpty) {
        if (gender == 'system') {
          if (defaultVoice is Map) {
            final name = defaultVoice['name']?.toString();
            if (name != null && name.isNotEmpty) {
              selectedVoice = {
                'name': name,
                'locale': defaultVoice['locale']?.toString() ?? 'en-US',
              };
            }
          }
        }
        for (final v in voices) {
          if (selectedVoice != null) break;
          if (v is! Map) continue;
          final name = (v['name'] ?? '').toString().toLowerCase();
          final metadataGender = (v['gender'] ?? '').toString().toLowerCase();
          final femaleName = name.contains('female') ||
              name.contains('woman') ||
              name.contains('zira') ||
              name.contains('samantha') ||
              name.contains('aria') ||
              name.contains('jenny') ||
              name.contains('libby') ||
              name.contains('susan');
          // "female" contains the substring "male", so explicitly exclude it.
          final maleName =
              (name.contains('male') && !name.contains('female')) ||
                  name.contains('david') ||
                  name.contains('alex') ||
                  name.contains('guy') ||
                  name.contains('mark') ||
                  name.contains('ryan') ||
                  name.contains('george') ||
                  name.contains('daniel');
          final matchesGender = gender == 'female'
              ? metadataGender == 'female' || femaleName
              : gender == 'male'
                  ? metadataGender == 'male' || maleName
                  : false;
          if (matchesGender) {
            final voiceName = v['name']?.toString();
            if (voiceName == null || voiceName.isEmpty) continue;
            selectedVoice = {
              'name': voiceName,
              'locale': v['locale']?.toString() ?? 'en-US',
            };
            matchedGenderVoice = true;
            break;
          }
        }
      }
      // Restore the engine's default after switching away from a voice that
      // was explicitly selected earlier.
      if (selectedVoice == null && defaultVoice is Map) {
        final name = defaultVoice['name']?.toString();
        if (name != null && name.isNotEmpty) {
          selectedVoice = {
            'name': name,
            'locale': defaultVoice['locale']?.toString() ?? 'en-US',
          };
        }
      }
      if (selectedVoice != null) await _tts.setVoice(selectedVoice);
      await _tts.setPitch(
        gender != 'system' && !matchedGenderVoice
            ? fallbackPitchForGender(gender, pitch)
            : pitch,
      );
    } catch (e) {
      debugPrint('[VoiceService] ApplySettings error: $e');
    }
  }

  // ── Speak ──────────────────────────────────────────────────────────────
  Future<void> speak(String text) async {
    if (!isEnabled) return;
    if (text.isEmpty) return;
    if (kIsWeb) {
      await browser_voice.speakBrowserNotification(
        text,
        rate: rate * 2,
        pitch: pitch,
        volume: volume,
        gender: gender,
      );
      return;
    }
    if (!_isSupported) return;
    try {
      await init();
      await _applySettings();
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('[VoiceService] Speak error: $e');
    }
  }

  /// Convenience: builds a natural reminder sentence.
  Future<void> speakReminder(String taskTitle) async {
    await speak("Your task '$taskTitle' starts now.");
  }

  Future<void> speakWakeUp() async {
    await speak('Good morning! Time to wake up and start your day!');
  }

  Future<void> speakSleep() async {
    await speak('Time to sleep. Good night! Rest well.');
  }

  Future<void> speakWater() async {
    await speak('Time to drink some water. Stay hydrated!');
  }

  Future<void> speakBreak() async {
    await speak('Take a short break. Relax for a few minutes.');
  }

  Future<void> speakWorkout() async {
    await speak("Don't forget your workout. Let's get moving!");
  }

  Future<void> testVoice() async {
    await speak(
      'Hello! This is how your voice notifications will sound. Smart Task Manager Pro is ready to help you stay productive!',
    );
  }

  Future<void> stop() async {
    if (!_isSupported) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
