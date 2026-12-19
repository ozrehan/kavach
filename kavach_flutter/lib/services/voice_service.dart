import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../client.dart';
import 'api_keys.dart';
import 'settings.dart';

/// Speaks text with Gnani voice (via server) first; if that fails or
/// no Gnani key is set, falls back to offline device TTS so the agent
/// never goes silent. English (en-IN) is the default language.
class VoiceService {
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();

  Future<void> speak(String text, String language, {double? rate}) async {
    if (text.trim().isEmpty) return;
    settings.lastSpoken = text;
    try {
      final b64 = await client.agent
          .speak(
            text,
            language,
            appGnaniApiKey: apiKeys.orNull(ApiKeyKind.gnani),
          )
          .timeout(const Duration(seconds: 3));
      if (b64.isNotEmpty) {
        await _player.stop();
        await _player.play(BytesSource(base64Decode(b64)));
        await _player.onPlayerComplete.first.timeout(
          const Duration(seconds: 30),
          onTimeout: () => PlayerState.completed,
        );
        return;
      }
    } catch (_) {
      // Fall through to offline TTS.
    }
    try {
      final available = await _tts.isLanguageAvailable(language);
      await _tts.setLanguage(available == true ? language : 'en-IN');
      await _tts.setSpeechRate(rate ?? settings.voiceSpeed);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(text).timeout(const Duration(seconds: 25));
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
