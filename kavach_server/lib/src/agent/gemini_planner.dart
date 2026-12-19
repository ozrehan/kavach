import 'dart:convert';

import 'agent_planner.dart';

/// Gemini next-action planner for the phone-control agent loop:
/// perceive accessibility elements -> Gemini plans ONE next action
/// as JSON -> app executes with cursor -> verify -> replan, until
/// done or 20 steps. Pattern inspired by Mobilerun/DroidRun and
/// Open-AutoGLM (see README); implemented here, no code copied.
///
/// The Gemini key comes only from the app secure storage (sent per
/// call, never stored/logged) or server passwords (`geminiApiKey`).
/// Model name is configurable via the `geminiModel` password entry.
const defaultGeminiModel = 'gemini-flash-latest';

const allowedAgentActions = <String>{
  'open_app',
  'tap_text',
  'type_text',
  'scroll',
  'scroll_up',
  'back',
  'home',
  'wait',
  'read_screen',
  'confirm',
  'done',
  'takeover',
};

String buildGeminiPlannerPrompt({
  required String goal,
  required String screenText,
  required List<String> history,
  required String language,
}) {
  final screen = screenText.length > 5000
      ? screenText.substring(0, 5000)
      : screenText;
  return '''
You are Kavach, an AI phone-control agent. You operate the user's
Android phone one step at a time through its accessibility tree.
Goal: $goal
Reply language: ${language == 'hi-IN' ? 'Hindi' : language == 'te-IN' ? 'Telugu' : 'English'} ($language). The label and spoken fields MUST be in that language; target/text stay exact screen text.
Steps already done: ${history.isEmpty ? 'none' : history.join('; ')}
Current screen elements (text | clickable/editable | bounds centre):
$screen

Reply ONLY one JSON object for the SINGLE next action:
{"action":"tap_text","target":"Send","text":"","label":"Tap Send","spoken":"Tapping Send"}
Allowed actions: ${allowedAgentActions.join(', ')}.
Rules:
- target must be visible element text (for tap_text/open_app), text is
  what to type (for type_text).
- Before send/call/pay/delete/submit/order/book/login use
  {"action":"confirm","target":"Send"} so the user approves first.
- NEVER enter PIN, OTP, password or captcha, and never confirm a
  payment. If the screen or goal needs those, reply
  {"action":"takeover","label":"Secure screen, you take over"}.
- If the goal is already achieved on this screen, reply
  {"action":"done","label":"Done","spoken":"Task complete"}.
- If the needed element is not visible, scroll or go back; do not
  invent elements that are not on screen.
''';
}

/// Parses Gemini JSON into one safe next action. Any unsafe or
/// invalid output returns null so the caller falls back to rules.
AgentActionData? parseGeminiNextAction(String raw) {
  try {
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    final j = jsonDecode(raw.substring(start, end + 1));
    if (j is! Map) return null;
    final action = '${j['action'] ?? ''}'.trim();
    if (!allowedAgentActions.contains(action)) return null;
    final target = '${j['target'] ?? ''}'.trim();
    final text = '${j['text'] ?? ''}'.trim();
    final label = '${j['label'] ?? action}'.trim();
    final spoken = '${j['spoken'] ?? label}'.trim();
    final blob = '$action $target $text $label'.toLowerCase();
    if (action != 'takeover' &&
        (blob.contains('pin') ||
            blob.contains('otp') ||
            blob.contains('password') ||
            blob.contains('captcha'))) {
      return null;
    }
    final confirm =
        action == 'confirm' ||
        needsConfirmLabel(target) ||
        needsConfirmLabel(label);
    return AgentActionData(
      action: action == 'done' || action == 'takeover'
          ? action
          : 'agent_gemini',
      title: 'Agent task',
      label: label,
      safety: action == 'takeover'
          ? 'BLOCKED'
          : confirm
          ? 'NEEDS_CONFIRM'
          : 'SAFE',
      spokenText: spoken.isEmpty ? label : spoken,
      params:
          '$action|${target.replaceAll('|', ' ')}|'
          '${text.replaceAll('|', ' ')}|${confirm ? 1 : 0}',
    );
  } catch (_) {
    return null;
  }
}
