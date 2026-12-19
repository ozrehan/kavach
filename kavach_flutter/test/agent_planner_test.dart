import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/services/agent_planner.dart';
import 'package:kavach/services/cursor_service.dart';
import 'package:kavach/services/element_matcher.dart';

void main() {
  group('agent planner templates', () {
    test('whatsapp is multi-step with confirm gate', () {
      final plan = parseAgentTask('Message Amma on WhatsApp: I am coming home');
      expect(plan.isActionable, isTrue);
      expect(plan.steps.length, greaterThanOrEqualTo(5));
      expect(
        plan.steps.any((s) => s.action == AgentAction.confirmGate),
        isTrue,
      );
      expect(plan.safety, 'NEEDS_CONFIRM');
      expect(plan.steps[3].text, 'I am coming home');
    });

    test('all seven templates produce actionable plans', () {
      expect(taskTemplates.length, 7);
      for (final (label, command) in taskTemplates) {
        final plan = parseAgentTask(command);
        expect(plan.isActionable, isTrue, reason: label);
      }
    });

    test('call, maps, wifi, shopping, search, form specifics', () {
      expect(parseAgentTask('Call Amma').steps.first.target, 'Phone');
      expect(
        parseAgentTask('Directions to Charminar').steps.first.target,
        'Maps',
      );
      expect(
        parseAgentTask('Open Settings and tap Wi-Fi').steps[2].target,
        'Wi-Fi',
      );
      expect(
        parseAgentTask('Search for shoes on Amazon').steps.first.target,
        'Amazon',
      );
      expect(
        parseAgentTask('Search for weather today').steps.first.target,
        'Chrome',
      );
      final form = parseAgentTask('Fill the form name: Rehan, city: Hyderabad');
      expect(form.steps.any((s) => s.text == 'Rehan'), isTrue);
      expect(
        form.steps.any((s) => s.action == AgentAction.confirmGate),
        isTrue,
      );
    });

    test('next local step advances with history', () {
      const goal = 'Message Amma on WhatsApp: hi';
      expect(nextLocalStep(goal, 0).action, AgentAction.openApp);
      expect(nextLocalStep(goal, 4).action, AgentAction.confirmGate);
      expect(nextLocalStep(goal, 99).action, AgentAction.done);
    });

    test('PIN/OTP/password/captcha blocked, stop detected', () {
      for (final goal in [
        'Enter my UPI PIN and pay',
        'Type the OTP for me',
        'Enter password and login',
        'Solve the captcha',
      ]) {
        expect(parseAgentTask(goal).isBlocked, isTrue, reason: goal);
      }
      expect(isStopCommand('stop'), isTrue);
      expect(isStopCommand('ruko'), isTrue);
      expect(isStopCommand('Message Amma'), isFalse);
    });
  });

  group('server params', () {
    test('next action parses with confirm flag', () {
      final step = stepFromServerParams('tap_text|Amma||0', 'Tap Amma');
      expect(step!.action, AgentAction.tapText);
      expect(step.target, 'Amma');
      expect(step.needsConfirm, isFalse);
      final send = stepFromServerParams('confirm|Send||1', 'Confirm send');
      expect(send!.action, AgentAction.confirmGate);
      expect(send.needsConfirm, isTrue);
    });

    test('secret step from any planner becomes takeover', () {
      final step = stepFromServerParams(
        'type_text||1234|0',
        'Enter PIN',
      );
      expect(step!.action, AgentAction.takeover);
    });

    test('garbage params rejected', () {
      expect(stepFromServerParams('hack|x||0', 'x'), isNull);
      expect(stepFromServerParams('', 'x'), isNull);
    });
  });

  group('element matcher', () {
    ScreenElement el(String text, {bool click = true, bool pw = false}) =>
        ScreenElement(
          text: text,
          clickable: click,
          editable: false,
          password: pw,
          x: 100,
          y: 200,
        );

    test('exact, synonym and fuzzy match; unrelated does not', () {
      expect(bestElement('Send', [el('Send')])?.label, 'Send');
      expect(bestElement('wifi', [el('Wi-Fi')])?.label, 'Wi-Fi');
      expect(bestElement('Setings', [el('Settings')])?.label, 'Settings');
      expect(bestElement('Send', [el('Gallery')]), isNull);
    });

    test('password element never tapped; describe carries bounds', () {
      expect(bestElement('PIN', [el('PIN', pw: true)]), isNull);
      expect(el('Send').describe(), contains('clickable'));
      expect(el('Send').describe(), contains('100,200'));
    });
  });

  group('cursor speed', () {
    test('slow > normal > fast, unknown falls back', () {
      expect(cursorDurationMs('slow'), greaterThan(cursorDurationMs('normal')));
      expect(cursorDurationMs('normal'), greaterThan(cursorDurationMs('fast')));
      expect(cursorDurationMs('whatever'), cursorDurationMs('normal'));
      expect(cursorSpeedLabel('whatever'), 'Normal');
    });
  });
}
