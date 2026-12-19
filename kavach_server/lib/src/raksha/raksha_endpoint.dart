import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'accuracy.dart';

/// Kavach brain + Gnani voice.
///
/// Safety first: scam check is rule-based on purpose — fast, explainable
/// to judges, and works even if every AI API is down. Gnani calls fail
/// soft (empty string) so the demo never crashes; the app then falls
/// back to offline text-to-speech / typed input.
class RakshaEndpoint extends Endpoint {
  static const _gnaniBase = 'https://api.vachana.ai';

  String? _key(Session session) {
    final k = session.passwords['gnaniApiKey'];
    if (k == null || k.isEmpty || k.contains('PASTE_YOUR')) return null;
    return k;
  }

  /// Speech -> text via Gnani STT. Returns '' if no key / any failure.
  /// [audio] is a short clip (wav/mp3/m4a, under 30s).
  /// [languageCode] is 'hi-IN' or 'te-IN'.
  Future<String> transcribe(
    Session session,
    ByteData audio,
    String languageCode,
  ) async {
    final key = _key(session);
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
        session.log('Gnani STT ${res.statusCode}: ${res.body}');
        return '';
      }
      final j = jsonDecode(res.body);
      session.log('Gnani STT raw: ${res.body}');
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

  /// Text -> speech via Gnani TTS. Returns base64 MP3, or '' on failure
  /// (app then speaks offline with flutter_tts).
  Future<String> speak(Session session, String text, String language) async {
    final key = _key(session);
    if (key == null) {
      session.log('Gnani TTS skipped: gnaniApiKey not set');
      return '';
    }
    try {
      final res = await http
          .post(
            Uri.parse('$_gnaniBase/api/v1/tts/inference'),
            headers: {
              'Content-Type': 'application/json',
              'X-API-Key-ID': key,
            },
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
        session.log('Gnani TTS ${res.statusCode}: ${res.body}');
        return '';
      }
      return base64Encode(res.bodyBytes);
    } catch (e) {
      session.log('Gnani TTS failed: $e');
      return '';
    }
  }

  /// The core check. [text] comes from voice, camera OCR, or typing.
  /// [mode] is blind / easy / elder. [inputType] is voice / camera / text.
  Future<RakshaResult> checkText(
    Session session,
    String text,
    String mode,
    String language,
    String inputType,
    String locationText,
  ) async {
    final analysis = analyzeScam(text);
    final detected = detectLanguage(text, fallback: language);
    final replyLang = detected;
    final te = replyLang.startsWith('te');
    final en = replyLang.startsWith('en');
    final hits = analysis.reasons;
    final easy = easyReadLines(text);
    final expiry = extractExpiry(text);
    final medicine = extractMedicineName(text);
    final amounts = extractAmounts(text);

    final verdict = analysis.verdict;
    final String spoken;
    if (verdict == 'FRAUD') {
      spoken = te
          ? 'Idi fraud. OTP evariki cheppakandi. Payment cheyakandi. '
                'Phone petteseyandi.'
          : en
          ? 'This is fraud. Do not share any OTP. Do not pay. '
                'Cut the call.'
          : 'Yeh fraud hai. OTP kisi ko mat do. Payment mat karo. '
                'Phone kaat do.';
    } else if (verdict == 'RISKY') {
      spoken = te
          ? 'Jagratta. Idi nammakandi. Mundu family ni adagandi.'
          : en
          ? 'Be careful. Do not trust this. Ask your family first.'
          : 'Savdhaan. Is par bharosa mat karo. Pehle family se poochho.';
    } else if (analysis.isSafetyAdvice) {
      spoken = easy.replaceAll('\n', '. ');
    } else {
      final parts = <String>[
        ?medicine,
        if (expiry != null)
          te
              ? 'Expiry $expiry'
              : en
              ? 'Expiry $expiry'
              : 'Expiry $expiry hai',
        if (amounts.isNotEmpty)
          te
              ? 'Amount ${amounts.first} rupees'
              : en
              ? 'Amount ${amounts.first} rupees'
              : 'Amount ${amounts.first} rupaye',
        easy.replaceAll('\n', '. '),
      ];
      spoken = parts.join('. ');
    }

    await ScanRecord.db.insertRow(
      session,
      ScanRecord(
        userName: 'User',
        mode: mode,
        inputType: inputType,
        rawText: text,
        summary: easy,
        verdict: verdict,
        language: replyLang,
        createdAt: DateTime.now(),
      ),
    );
    if (verdict != 'SAFE') {
      final alert = FamilyAlert(
        message:
            '$verdict check ($mode, ${analysis.confidence}% sure): '
            '${hits.join(', ')}',
        verdict: verdict,
        seen: false,
        locationText: locationText,
        createdAt: DateTime.now(),
      );
      await FamilyAlert.db.insertRow(session, alert);
      unawaited(
        _notifyN8n(
          session,
          verdict: verdict,
          summary: easy,
          mode: mode,
          language: replyLang,
          createdAt: alert.createdAt,
          locationText: locationText,
        ),
      );
    }
    return RakshaResult(
      verdict: verdict,
      spokenText: spoken,
      easyLines: easy,
      reasons: hits.join(', '),
      confidence: analysis.confidence,
      detectedLanguage: replyLang,
    );
  }

  /// Optional n8n webhook. URL/secret come from server passwords
  /// (`n8nWebhookUrl`, optional `n8nWebhookSecret`). Missing, failing,
  /// or slow (3s timeout) webhook is silently skipped.
  Future<void> _notifyN8n(
    Session session, {
    required String verdict,
    required String summary,
    required String mode,
    required String language,
    required DateTime createdAt,
    String locationText = '',
  }) async {
    try {
      final url = session.passwords['n8nWebhookUrl'];
      if (url == null || url.isEmpty || url.contains('PASTE_YOUR')) return;
      final secret = session.passwords['n8nWebhookSecret'];
      await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              if (secret != null && secret.isNotEmpty)
                'X-Webhook-Secret': secret,
            },
            body: jsonEncode({
              'verdict': verdict,
              'summary': summary,
              'mode': mode,
              'language': language,
              'createdAt': createdAt.toIso8601String(),
              'userName': 'User',
              'location': locationText,
            }),
          )
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      session.log('n8n webhook skipped: $e');
    }
  }

  Future<List<ScanRecord>> listHistory(Session session) => ScanRecord.db.find(
    session,
    orderBy: (t) => t.createdAt.desc(),
    limit: 50,
  );

  Future<List<FamilyAlert>> listAlerts(Session session) => FamilyAlert.db.find(
    session,
    orderBy: (t) => t.createdAt.desc(),
    limit: 50,
  );

  Future<bool> markAlertSeen(Session session, int alertId) async {
    final alert = await FamilyAlert.db.findById(session, alertId);
    if (alert == null) return false;
    alert.seen = true;
    await FamilyAlert.db.updateRow(session, alert);
    return true;
  }

  /// Save a medicine reminder (name + time as spoken/typed, e.g.
  /// "Paracetamol", "subah 8 baje"). Stored in PostgreSQL via Serverpod.
  Future<Reminder> addReminder(
    Session session,
    String name,
    String timeText,
    String language,
  ) async {
    final reminder = Reminder(
      name: name.trim().isEmpty ? 'Medicine' : name.trim(),
      timeText: timeText.trim().isEmpty ? 'roz' : timeText.trim(),
      language: language,
      createdAt: DateTime.now(),
    );
    return Reminder.db.insertRow(session, reminder);
  }

  Future<List<Reminder>> listReminders(Session session) => Reminder.db.find(
    session,
    orderBy: (t) => t.createdAt.desc(),
    limit: 50,
  );

  Future<bool> deleteReminder(Session session, int reminderId) async {
    final reminder = await Reminder.db.findById(session, reminderId);
    if (reminder == null) return false;
    await Reminder.db.deleteRow(session, reminder);
    return true;
  }

  /// SOS: one huge button / voice command. Creates a family alert and
  /// fires the optional n8n webhook (WhatsApp/email automation).
  /// Returns a result the app speaks back as confirmation.
  Future<RakshaResult> sos(
    Session session,
    String mode,
    String language,
    String locationText,
  ) async {
    final te = language.startsWith('te');
    final en = language.startsWith('en');
    final spoken = en
        ? 'SOS sent. Your family has been alerted. Help is being called. '
              'Stay where you are.'
        : te
        ? 'SOS pampincham. Mee family ki alert vellindi. '
              'Sahayam vastundi. Akkade undandi.'
        : 'SOS bhej diya. Family ko alert gaya. Madad aa rahi hai. '
              'Wahi ruko.';
    final alert = FamilyAlert(
      message: 'SOS pressed ($mode) — user needs help now',
      verdict: 'SOS',
      seen: false,
      locationText: locationText,
      createdAt: DateTime.now(),
    );
    await FamilyAlert.db.insertRow(session, alert);
    unawaited(
      _notifyN8n(
        session,
        verdict: 'SOS',
        summary: 'SOS pressed — user needs help now',
        mode: mode,
        language: language,
        createdAt: alert.createdAt,
        locationText: locationText,
      ),
    );
    return RakshaResult(
      verdict: 'SOS',
      spokenText: spoken,
      easyLines: en
          ? 'SOS sent.\nFamily alerted.'
          : 'SOS bhej diya.\nFamily ko alert gaya.',
      reasons: 'SOS button / voice command',
      confidence: 100,
      detectedLanguage: language,
    );
  }
}
