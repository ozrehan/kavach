import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'agent_planner.dart';
import 'gemini_planner.dart';

/// Kavach agent brain + Gnani voice. The ONLY backend surface:
/// - [planAgentTask]: perceive -> plan ONE next action (Gemini when a
///   key is configured, Dart rules otherwise). The app executes,
///   verifies, and calls again until done / max 20 steps.
/// - [transcribe] / [speak]: Gnani STT/TTS, fail-soft (empty string)
///   so the app falls back to on-device speech.
///
/// Keys: app-supplied (Settings, secure device storage) first, then
/// server `passwords.yaml`. Keys are never logged or stored.
class AgentEndpoint extends Endpoint {
  static const _gnaniBase = 'https://api.vachana.ai';

  String? _usableKey(String? appKey, String? serverKey) {
    for (final k in [appKey, serverKey]) {
      if (k != null && k.trim().isNotEmpty && !k.contains('PASTE_YOUR')) {
        return k.trim();
      }
    }
    return null;
  }

  String? _gnaniKey(Session session, String? appKey) =>
      _usableKey(appKey, session.passwords['gnaniApiKey']);

  AgentPlanResult _toResult(AgentActionData d) => AgentPlanResult(
    action: d.action,
    title: d.title,
    steps: d.label,
    safety: d.safety,
    spokenText: d.spokenText,
    params: d.params,
  );

  /// Plan the next phone-control action.
  /// [screenText] is the perceived accessibility elements, one per
  /// line. [historyText] is pipe-joined executed steps.
  Future<AgentPlanResult> planAgentTask(
    Session session,
    String goal,
    String screenText,
    String historyText,
    String language, {
    String? appGeminiApiKey,
  }) async {
    final history = historyText.trim().isEmpty
        ? <String>[]
        : historyText.split('|');
    final rules = planNextAction(
      goal: goal,
      screenText: screenText,
      history: history,
    );
    // Hard safety gates never go to the model.
    if (rules.safety == 'BLOCKED') return _toResult(rules);
    final key = _usableKey(appGeminiApiKey, session.passwords['geminiApiKey']);
    if (key == null) return _toResult(rules);
    try {
      final model = session.passwords['geminiModel'] ?? defaultGeminiModel;
      final res = await http
          .post(
            Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/'
              '$model:generateContent',
            ),
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': key,
            },
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text': buildGeminiPlannerPrompt(
                        goal: goal,
                        screenText: screenText,
                        history: history,
                        language: language,
                      ),
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) {
        session.log('Gemini planner ${res.statusCode}, rules fallback');
        return _toResult(rules);
      }
      final j = jsonDecode(res.body);
      final parts =
          (((j as Map)['candidates'] as List?)?.first as Map?)?['content']
              as Map?;
      final textOut =
          ((parts?['parts'] as List?)?.first as Map?)?['text'] as String?;
      final gemini = textOut == null ? null : parseGeminiNextAction(textOut);
      return _toResult(gemini ?? rules);
    } catch (e) {
      session.log('Gemini planner failed, rules fallback: $e');
      return _toResult(rules);
    }
  }

  /// Speech -> text via Gnani STT. Returns '' if no key / failure.
  Future<String> transcribe(
    Session session,
    ByteData audio,
    String languageCode, {
    String? appGnaniApiKey,
  }) async {
    final key = _gnaniKey(session, appGnaniApiKey);
    if (key == null) {
      session.log('Gnani STT skipped: gnaniApiKey not set');
      return '';
    }
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$_gnaniBase/stt/v3'))
        ..headers['X-API-Key-ID'] = key
        ..fields['language_code'] = languageCode
        ..fields['format'] = 'transcribe'
        ..files.add(
          http.MultipartFile.fromBytes(
            'audio_file',
            audio.buffer.asUint8List(audio.offsetInBytes, audio.lengthInBytes),
            filename: 'clip.wav',
          ),
        );
      final res = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 30)),
      );
      if (res.statusCode != 200) {
        session.log('Gnani STT failed: ${res.statusCode}');
        return '';
      }
      final j = jsonDecode(res.body);
      if (j is Map) {
        for (final f in ['transcript', 'text', 'transcription']) {
          if (j[f] is String && (j[f] as String).isNotEmpty) {
            return j[f] as String;
          }
        }
        final r = j['result'];
        if (r is Map && r['transcript'] is String) {
          return r['transcript'] as String;
        }
      }
      return '';
    } catch (e) {
      session.log('Gnani STT failed: $e');
      return '';
    }
  }

  /// Text -> speech via Gnani TTS. Base64 MP3, or '' on failure
  /// (app then speaks with offline device TTS).
  Future<String> speak(
    Session session,
    String text,
    String language, {
    String? appGnaniApiKey,
  }) async {
    final key = _gnaniKey(session, appGnaniApiKey);
    if (key == null) {
      session.log('Gnani TTS skipped: gnaniApiKey not set');
      return '';
    }
    try {
      final res = await http
          .post(
            Uri.parse('$_gnaniBase/api/v1/tts/inference'),
            headers: {'Content-Type': 'application/json', 'X-API-Key-ID': key},
            body: jsonEncode({
              'text': text,
              'voice': 'Shivani',
              'model': 'timbre-v3.0',
              'language': language,
              'audio_config': {
                'container': 'mp3',
                'bitrate': '64k',
                'sample_rate': 24000,
              },
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        session.log('Gnani TTS failed: ${res.statusCode}');
        return '';
      }
      return base64Encode(res.bodyBytes);
    } catch (e) {
      session.log('Gnani TTS failed: $e');
      return '';
    }
  }
}
