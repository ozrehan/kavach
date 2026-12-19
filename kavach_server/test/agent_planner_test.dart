import 'package:kavach_server/src/agent/agent_planner.dart';
import 'package:test/test.dart';

void main() {
  group('rules next-action planner', () {
    test('whatsapp sequence advances one action per history entry', () {
      const goal = 'Message Amma on WhatsApp: I am coming home';
      final first = planNextAction(goal: goal, screenText: '', history: []);
      expect(first.params, startsWith('open_app|WhatsApp|'));
      final typed = planNextAction(
        goal: goal,
        screenText: 'Amma',
        history: ['open_app:WhatsApp:ok', 'wait::ok', 'tap_text:Amma:ok'],
      );
      expect(typed.params, startsWith('type_text||I am coming home|'));
      final confirm = planNextAction(
        goal: goal,
        screenText: 'Send',
        history: List.filled(4, 'x:ok'),
      );
      expect(confirm.params, startsWith('confirm|Send|'));
      expect(confirm.safety, 'NEEDS_CONFIRM');
      final done = planNextAction(
        goal: goal,
        screenText: '',
        history: List.filled(6, 'x:ok'),
      );
      expect(done.action, 'done');
    });

    test('templates: call, maps, wifi, shopping, web search, form', () {
      String first(String goal) =>
          planNextAction(goal: goal, screenText: '', history: []).params;
      expect(first('Call Amma'), contains('open_app|Phone'));
      expect(
        first('Directions to Charminar'),
        contains('open_app|Maps'),
      );
      expect(
        first('Open Settings and tap Wi-Fi'),
        contains('open_app|Settings'),
      );
      expect(
        first('Search for shoes on Amazon'),
        contains('open_app|Amazon'),
      );
      expect(first('Search for weather today'), contains('open_app|Chrome'));
      final form = templateSteps('Fill the form name: Rehan, city: Hyderabad');
      expect(form.any((s) => s.action == 'confirm'), isTrue);
      expect(form.any((s) => s.text == 'Rehan'), isTrue);
    });

    test('PIN/OTP/password/captcha goals are hard blocked', () {
      for (final goal in [
        'Enter my UPI PIN and pay',
        'Type the OTP for me',
        'Enter password and login',
        'Solve the captcha',
      ]) {
        final p = planNextAction(goal: goal, screenText: '', history: []);
        expect(p.safety, 'BLOCKED', reason: goal);
        expect(p.action, 'blocked', reason: goal);
      }
    });

    test('secure screen mid-task hands over to the human', () {
      final p = planNextAction(
        goal: 'Message Amma on WhatsApp: hi',
        screenText: 'Enter PIN to continue',
        history: ['open_app:WhatsApp:ok'],
      );
      expect(p.action, 'takeover');
      expect(p.safety, 'BLOCKED');
    });

    test('unknown goal asks for a clearer task', () {
      final p = planNextAction(
        goal: 'do the thing',
        screenText: '',
        history: [],
      );
      expect(p.safety, 'NEEDS_INFO');
    });
  });
}
