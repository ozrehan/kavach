import 'package:kavach_server/src/agent/gemini_planner.dart';
import 'package:test/test.dart';

void main() {
  group('Gemini next-action parse + safety', () {
    test('valid single action parses', () {
      final p = parseGeminiNextAction(
        '{"action":"tap_text","target":"Amma","label":"Tap Amma chat",'
        '"spoken":"Opening chat with Amma"}',
      );
      expect(p, isNotNull);
      expect(p!.action, 'agent_gemini');
      expect(p.params, 'tap_text|Amma||0');
    });

    test('send tap is flagged needs-confirm', () {
      final p = parseGeminiNextAction(
        '{"action":"tap_text","target":"Send","label":"Tap Send"}',
      );
      expect(p!.safety, 'NEEDS_CONFIRM');
      expect(p.params, endsWith('|1'));
    });

    test('PIN/OTP/password steps rejected, rules fallback', () {
      for (final raw in [
        '{"action":"type_text","text":"1234","label":"Enter PIN"}',
        '{"action":"type_text","text":"999999","label":"Type OTP"}',
        '{"action":"type_text","text":"secret","label":"Enter password"}',
      ]) {
        expect(parseGeminiNextAction(raw), isNull, reason: raw);
      }
    });

    test('unknown action rejected; done and takeover pass', () {
      expect(
        parseGeminiNextAction('{"action":"hack","label":"x"}'),
        isNull,
      );
      expect(
        parseGeminiNextAction('{"action":"done","label":"Done"}')!.action,
        'done',
      );
      expect(
        parseGeminiNextAction(
          '{"action":"takeover","label":"Enter PIN screen"}',
        )!.action,
        'takeover',
      );
    });

    test('prompt carries goal, elements, history, safety rules', () {
      final prompt = buildGeminiPlannerPrompt(
        goal: 'Message Amma on WhatsApp',
        screenText: 'Amma | clickable | 100,200',
        history: ['open_app:WhatsApp:ok'],
        language: 'en-IN',
      );
      expect(prompt, contains('Message Amma on WhatsApp'));
      expect(prompt, contains('Amma | clickable'));
      expect(prompt, contains('NEVER enter PIN'));
      expect(prompt, contains('SINGLE next action'));
    });
  });
}
