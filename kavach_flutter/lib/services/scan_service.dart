import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_keys.dart';
import 'ocr_fallback.dart';

/// Universal scan reading: Gemini vision first (saved key), OCR
/// fallback. Reads ANYTHING in frame — medicine, notice, bill,
/// signboard, book page, currency, QR, product label, object or
/// surroundings — not only medicine.
/// One Live Guide reading: where to go, what is in the way, what
/// the thing in front is, and the exact words to speak.
class LiveGuideResult {
  const LiveGuideResult({
    required this.direction,
    required this.obstacle,
    required this.thing,
    required this.distance,
    required this.speak,
  });

  /// left / right / straight / stop / unclear
  final String direction;

  /// Obstacle in the middle, or '' when the path looks clear.
  final String obstacle;

  /// What the main thing in front is (currency note, medicine,
  /// signboard, person, vehicle, stairs, door, ...).
  final String thing;

  /// Honest rough distance, e.g. 'about 2 steps' or 'far'.
  final String distance;

  /// Short English sentence to speak aloud.
  final String speak;

  bool get urgent => direction == 'stop' || obstacle.trim().isNotEmpty;
}

/// Parses Gemini's Live Guide JSON. Falls back to treating the raw
/// reply as the spoken line so guidance never goes silent.
LiveGuideResult parseLiveGuide(String raw) {
  final text = raw.trim();
  try {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      final data =
          jsonDecode(text.substring(start, end + 1)) as Map<String, dynamic>;
      String field(String key) => (data[key] ?? '').toString().trim();
      final speak = field('speak');
      if (speak.isNotEmpty) {
        var direction = field('direction').toLowerCase();
        if (!['left', 'right', 'straight', 'stop'].contains(direction)) {
          direction = 'unclear';
        }
        return LiveGuideResult(
          direction: direction,
          obstacle: field('obstacle'),
          thing: field('thing'),
          distance: field('distance'),
          speak: speak,
        );
      }
    }
  } catch (_) {
    // Fall through to raw text.
  }
  return LiveGuideResult(
    direction: 'unclear',
    obstacle: '',
    thing: '',
    distance: '',
    speak: text,
  );
}

/// Speech throttle for Live Guide: speak when the guidance changes,
/// always speak urgent warnings, and repeat at most every 12s when
/// nothing changed so the user is not spammed every frame.
bool shouldSpeakGuide({
  required String previous,
  required LiveGuideResult next,
  required Duration sinceLastSpoken,
}) {
  if (next.speak.trim().isEmpty) return false;
  if (next.urgent && next.speak != previous) return true;
  if (next.speak != previous) return true;
  return sinceLastSpoken >= const Duration(seconds: 12);
}

class ScanService {
  // gemini-flash-latest first: verified working with the user's key;
  // the pinned 2.5 models errored on generateContent for that key.
  static const _models = [
    'gemini-flash-latest',
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
  ];

  static String liveGuidePromptFor(String language) =>
      'You are Kavach Live Guide, eyes for a blind person walking '
      'with the phone camera facing forward. Look at this frame and '
      'reply ONLY with JSON, no other text: '
      '{"direction":"left|right|straight|stop",'
      '"obstacle":"obstacle in the middle of the path, or empty",'
      '"thing":"main thing in front: currency note with '
      'denomination, medicine, signboard text, person, vehicle, '
      'stairs, door, wall, chair, or other",'
      '"distance":"honest rough distance like about 2 steps, '
      'near, or far; say unclear if unsure",'
      '"speak":"one short simple sentence in ${_languageName(language)} to speak now"}. '
      'Rules: if anything blocks the middle close ahead, direction '
      'must be stop and speak must start with Stop and name it. '
      'Guide around obstacles: left or right. If path is clear, '
      'straight. Name currency denomination, medicine, signboard '
      'text, person, vehicle, stairs or door when seen. Never '
      'invent; if blurry or dark, direction stop and speak: Stop, '
      'I cannot see clearly. Keep speak under 20 words.';

  static String scanPromptFor(String language) =>
      'You are Kavach, eyes for a blind or low-vision user. Look at '
      'this photo and read EVERYTHING useful aloud in simple '
      '${_languageName(language)}. '
      'It may be medicine, a notice, bill, signboard, book page, '
      'currency note, QR code, product label, an object, or the '
      'surroundings. First say what it is in one short line. Then '
      'read all visible text exactly, including numbers, amounts, '
      'dates, expiry and warnings. For a QR/UPI code, read the '
      'receiver name and amount if visible and warn to verify before '
      'paying. For currency, say the denomination. For surroundings, '
      'describe people, objects, obstacles and directions simply. '
      'Never invent text you cannot see; say unclear if unclear. '
      'Keep it short and clear for listening.';

  static String _languageName(String language) => switch (language) {
    'hi-IN' => 'Hindi',
    'te-IN' => 'Telugu',
    _ => 'English',
  };

  Future<String> readImage(
    Uint8List bytes, {
    String? question,
    String language = 'en-IN',
  }) async {
    final key = apiKeys.value(ApiKeyKind.gemini);
    if (key.isNotEmpty) {
      final answer = await _geminiVision(
        bytes,
        key,
        question: question,
        language: language,
      );
      if (answer != null && answer.trim().isNotEmpty) return answer.trim();
    }
    return '';
  }

  Future<String> ocrText(String path) => ocrFallbackText(path);

  /// Extracts all text from an uploaded file (image or PDF) with
  /// Gemini vision and the saved key. '' when no key / failure.
  Future<String> extractFileText(
    Uint8List bytes,
    String mimeType, {
    String language = 'en-IN',
  }) async {
    final key = apiKeys.value(ApiKeyKind.gemini);
    if (key.isEmpty) return '';
    final answer = await _geminiVision(
      bytes,
      key,
      language: language,
      mimeType: mimeType,
      promptOverride:
          'Extract ALL text from this file exactly, in reading '
          'order. Keep headings and numbers. Output only the text, '
          'no commentary. If there is no text, describe what you see '
          'in simple ${_languageName(language)}.',
      timeout: const Duration(seconds: 60),
    );
    return answer?.trim() ?? '';
  }

  /// One Live Guide frame -> guidance. Null when no key / no network
  /// (caller falls back to offline OCR text).
  Future<LiveGuideResult?> guideFrame(
    Uint8List bytes, {
    String language = 'en-IN',
  }) async {
    final key = apiKeys.value(ApiKeyKind.gemini);
    if (key.isEmpty) return null;
    final answer = await _geminiVision(
      bytes,
      key,
      promptOverride: liveGuidePromptFor(language),
      timeout: const Duration(seconds: 20),
    );
    if (answer == null || answer.trim().isEmpty) return null;
    return parseLiveGuide(answer);
  }

  Future<String?> _geminiVision(
    Uint8List bytes,
    String key, {
    String? question,
    String language = 'en-IN',
    String? promptOverride,
    String mimeType = 'image/jpeg',
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final prompt =
        promptOverride ??
        (question == null || question.trim().isEmpty
            ? scanPromptFor(language)
            : 'Answer this question about the photo in simple '
                  '${_languageName(language)}, '
                  'short and clear for listening. Read exact text/numbers '
                  'when asked. Never invent. Question: ${question.trim()}');
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(bytes),
              },
            },
          ],
        },
      ],
    });
    for (final model in _models) {
      try {
        final res = await http
            .post(
              Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
              ),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key,
              },
              body: body,
            )
            .timeout(timeout);
        if (res.statusCode != 200) continue;
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List<dynamic>?;
        if (candidates == null || candidates.isEmpty) continue;
        final content =
            (candidates.first as Map<String, dynamic>)['content']
                as Map<String, dynamic>?;
        final parts = content?['parts'] as List<dynamic>?;
        if (parts == null) continue;
        final text = parts
            .map((p) => (p as Map<String, dynamic>)['text'] ?? '')
            .join(' ')
            .trim();
        if (text.isNotEmpty) return text;
      } catch (_) {
        // Try the next model; OCR fallback runs after this.
      }
    }
    return null;
  }
}

final scanService = ScanService();
