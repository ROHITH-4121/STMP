import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hive_flutter/hive_flutter.dart';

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
  final bool _isSupported = !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS);

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Box get _box => Hive.box('settings');

  // ── Settings keys ─────────────────────────────────────────────────────
  static const String _keyEnabled = 'voice_enabled';
  static const String _keyGender = 'voice_gender'; // 'female', 'male', 'system'
  static const String _keyRate = 'voice_rate';
  static const String _keyPitch = 'voice_pitch';
  static const String _keyVolume = 'voice_volume';

  // ── Persisted settings getters ─────────────────────────────────────────
  bool get isEnabled => _box.get(_keyEnabled, defaultValue: true);
  String get gender => _box.get(_keyGender, defaultValue: 'system');
  double get rate => (_box.get(_keyRate, defaultValue: 0.5) as num).toDouble();
  double get pitch => (_box.get(_keyPitch, defaultValue: 1.0) as num).toDouble();
  double get volume => (_box.get(_keyVolume, defaultValue: 0.8) as num).toDouble();

  // ── Persisted settings setters ─────────────────────────────────────────
  Future<void> setEnabled(bool value) async =>
      await _box.put(_keyEnabled, value);

  Future<void> setGender(String value) async =>
      await _box.put(_keyGender, value);

  Future<void> setRate(double value) async =>
      await _box.put(_keyRate, value.clamp(0.1, 2.0));

  Future<void> setPitch(double value) async =>
      await _box.put(_keyPitch, value.clamp(0.5, 2.0));

  Future<void> setVolume(double value) async =>
      await _box.put(_keyVolume, value.clamp(0.0, 1.0));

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
      await _tts.setPitch(pitch);
      await _tts.setVolume(volume);
      await _tts.setLanguage('en-US');

      // Try to set voice gender if supported
      final voices = await _tts.getVoices as List?;
      if (voices != null && voices.isNotEmpty && gender != 'system') {
        for (final v in voices) {
          final name = (v['name'] ?? '').toString().toLowerCase();
          if (gender == 'female' && (name.contains('female') || name.contains('woman') || name.contains('zira') || name.contains('samantha'))) {
            await _tts.setVoice({'name': v['name'], 'locale': v['locale'] ?? 'en-US'});
            break;
          } else if (gender == 'male' && (name.contains('male') || name.contains('man') || name.contains('david') || name.contains('alex'))) {
            await _tts.setVoice({'name': v['name'], 'locale': v['locale'] ?? 'en-US'});
            break;
          }
        }
      }
    } catch (e) {
      debugPrint('[VoiceService] ApplySettings error: $e');
    }
  }

  // ── Speak ──────────────────────────────────────────────────────────────
  Future<void> speak(String text) async {
    if (!_isSupported) return;
    if (!isEnabled) return;
    if (text.isEmpty) return;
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
