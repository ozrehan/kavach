import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../client.dart';
import 'settings.dart';

/// Speaks text with Gnani voice (via server) first; if that fails or
/// no Gnani key is set, falls back to offline device TTS so the demo
/// never goes silent.
class VoiceService {
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();

  Future<void> speak(String text, String language, {double? rate}) async {
    if (text.trim().isEmpty) return;
    settings.lastSpoken = text;
    try {
      final b64 = await client.raksha.speak(text, language);
      if (b64.isNotEmpty) {
        await _player.stop();
        await _player.play(BytesSource(base64Decode(b64)));
        return;
      }
    } catch (_) {
      // Fall through to offline TTS.
    }
    try {
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(rate ?? settings.voiceSpeed);
      await _tts.speak(text);
    } catch (_) {
      // Nothing else we can do; text is still on screen.
    }
  }

  Future<void> repeatLast() async {
    if (settings.lastSpoken.isNotEmpty) {
      await speak(settings.lastSpoken, settings.language);
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
      await _tts.stop();
    } catch (_) {}
  }
}

final voiceService = VoiceService();

/// Short helper used by every page.
Future<void> say(String text) => voiceService.speak(text, settings.language);
