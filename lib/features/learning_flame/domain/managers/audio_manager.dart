import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Clean centralized manager for playbacks across interactive systems.
class InteractiveLessonAudioManager {
  static final InteractiveLessonAudioManager instance =
      InteractiveLessonAudioManager._();
  InteractiveLessonAudioManager._();

  final FlutterTts _tts = FlutterTts();
  bool _muted = false;

  bool get isMuted => _muted;

  void toggleMute() {
    _muted = !_muted;
  }

  /// Centralized logic to trigger system feedback sound or text-to-speech voice narrations.
  Future<void> playSystemSound(String feedbackType) async {
    if (_muted) return;
    switch (feedbackType) {
      case 'correct':
        await SystemSound.play(SystemSoundType.click);
        break;
      case 'incorrect':
        await HapticFeedback.heavyImpact();
        break;
      case 'button_tap':
        await SystemSound.play(SystemSoundType.click);
        break;
    }
  }

  /// Uses Flutter TTS to read hints or prompts aloud for high dynamic accessibility.
  Future<void> speakNarration(String text) async {
    if (_muted) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.speak(text);
    } catch (_) {
      // Gracefully fall back if TTS fails in sandbox container
    }
  }

  Future<void> stopAll() async {
    await _tts.stop();
  }
}
