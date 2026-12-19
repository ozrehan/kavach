/// Pure phone-control agent planner (Dart backend, rules fallback).
///
/// Pattern (implemented here, not copied): perceive the accessibility
/// tree -> plan ONE next action as JSON -> the app executes it with a
/// visible cursor -> verify the screen -> replan. Inspired by the
/// open-source Mobilerun/DroidRun agent loop and Open-AutoGLM's
/// action set + human-takeover safety idea. See README for citations.
///
/// Safety is hard: PIN/OTP/password/captcha/payment-confirm are never
/// planned. The agent stops and hands over to the human instead.
/// Send/call/pay/delete/submit/order steps require explicit confirm.
library;

class PlannedStep {
  final String action; // open_app|tap_text|type_text|scroll|scroll_up|
  // back|home|wait|read_screen|confirm|done|blocked|takeover|unknown
  final String target;
  final String text;
  final String label;
  final bool needsConfirm;
  const PlannedStep(
    this.action,
    this.label, {
    this.target = '',
    this.text = '',
    this.needsConfirm = false,
  });
}

class AgentActionData {
  final String action;
  final String title;
  final String label;
  final String safety; // SAFE | NEEDS_CONFIRM | BLOCKED | NEEDS_INFO
  final String spokenText;
  final String params; // action|target|text|needsConfirm
  const AgentActionData({
    required this.action,
    required this.title,
    required this.label,
    required this.safety,
    required this.spokenText,
    required this.params,
  });
}

const _blockedWords = [
  'enter pin',
  'pin dalo',
  'pin daalo',
  'enter otp',
  'otp dalo',
  'otp daalo',
  'share otp',
  'otp batao',
  'captcha',
  'enter password',
  'password dalo',
  'confirm payment',
  'payment confirm',
  'pay for me',
  'khud pay karo',
  'secretly',
  'chupke se',
  'bina bataye',
];

bool isBlockedGoal(String raw) {
  final t = raw.trim().toLowerCase();
  if (_blockedWords.any(t.contains)) return true;
  final secret =
      t.contains('pin') || t.contains('otp') || t.contains('password');
  final verb =
      t.contains('enter') ||
      t.contains('type') ||
      t.contains('dalo') ||
      t.contains('daalo') ||
      t.contains('share') ||
      t.contains('batao');
  return secret && verb;
}

bool needsConfirmLabel(String label) {
  final t = label.toLowerCase();
  return const [
    'send',
    'bhejo',
    'call',
    'pay',
    'payment',
    'delete',
    'hatao',
    'submit',
    'order',
    'buy now',
    'place order',
    'book',
    'login',
    'sign in',
    'checkout',
    'start navigation',
  ].any(t.contains);
}

String _clean(String s) => s
    .replaceAll(
      RegExp(
        r'\b(please|karo|kar do|dabao|tap|click|open|kholo|search|find|for)\b',
      ),
      ' ',
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _titleCase(String s) => s.isEmpty
    ? s
    : s
          .split(' ')
          .map(
            (w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}',
          )
          .join(' ');

String? _after(String t, List<String> markers) {
  for (final m in markers) {
    final i = t.indexOf(m);
    if (i >= 0) {
      final rest = t.substring(i + m.length).trim();
      if (rest.isNotEmpty) return rest;
    }
  }
  return null;
}

/// Deterministic template sequence for a goal. The rules planner
/// returns step [history.length] as the next action, so every call
/// is still perceive -> plan-next -> execute -> verify -> replan.
List<PlannedStep> templateSteps(String raw) {
  final goal = raw.trim();
  final t = goal.toLowerCase();

  // WhatsApp message to a named contact.
  if (t.contains('whatsapp')) {
    final contact =
        RegExp(
          r'(?:message|msg|text)\s+([a-z]{2,})',
        ).firstMatch(t)?.group(1) ??
        RegExp(r'([a-z]{2,})\s+ko').firstMatch(t)?.group(1) ??
        'Amma';
    final name = _titleCase(contact);
    var message =
        _after(goal, [':', 'say ', 'saying ', 'bolo ', 'likho ']) ?? '';
    if (message.toLowerCase().startsWith('message')) message = '';
    message = message.trim().isEmpty ? 'Hello' : message.trim();
    return [
      const PlannedStep('open_app', 'Open WhatsApp', target: 'WhatsApp'),
      const PlannedStep('wait', 'Wait for WhatsApp to load'),
      PlannedStep('tap_text', 'Open chat with $name', target: name),
      PlannedStep('type_text', 'Type message: $message', text: message),
      const PlannedStep(
        'confirm',
        'Confirm before sending the message',
        target: 'Send',
        needsConfirm: true,
      ),
      const PlannedStep('read_screen', 'Verify the message was sent'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Call a contact or number.
  if (RegExp(r'\b(call|phone karo|dial)\b').hasMatch(t)) {
    final number = RegExp(r'(\+?\d[\d ]{6,}\d)').firstMatch(t)?.group(1);
    final who = _clean(
      _after(t, ['call ', 'dial ']) ?? '',
    ).replaceAll(RegExp(r'\b(on|to)\b.*$'), '').trim();
    final name = number ?? _titleCase(who.isEmpty ? 'contact' : who);
    return [
      const PlannedStep('open_app', 'Open Phone', target: 'Phone'),
      const PlannedStep('wait', 'Wait for Phone to load'),
      if (number != null)
        PlannedStep('type_text', 'Type number $number', text: number)
      else
        PlannedStep('tap_text', 'Open $name', target: name),
      PlannedStep(
        'confirm',
        'Confirm before calling $name',
        target: 'Call',
        needsConfirm: true,
      ),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Maps directions.
  if (t.contains('directions') ||
      t.contains('navigate') ||
      t.contains('maps') ||
      t.contains('rasta') ||
      t.contains('route to')) {
    final dest = _clean(
      _after(t, ['directions to ', 'navigate to ', 'route to ', 'to ']) ??
          'destination',
    );
    final place = _titleCase(dest.isEmpty ? 'destination' : dest);
    return [
      const PlannedStep('open_app', 'Open Maps', target: 'Maps'),
      const PlannedStep('wait', 'Wait for Maps to load'),
      const PlannedStep('tap_text', 'Tap Search', target: 'Search'),
      PlannedStep('type_text', 'Type destination: $place', text: place),
      PlannedStep('tap_text', 'Open $place result', target: place),
      const PlannedStep(
        'tap_text',
        'Tap Directions',
        target: 'Directions',
      ),
      const PlannedStep('read_screen', 'Read the route aloud'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Shopping search (never buys without confirm; pay is blocked).
  final shopApp = t.contains('amazon')
      ? 'Amazon'
      : t.contains('flipkart')
      ? 'Flipkart'
      : t.contains('meesho')
      ? 'Meesho'
      : null;
  if (shopApp != null || t.contains('shop for') || t.contains('shopping')) {
    final app = shopApp ?? 'Amazon';
    final query = _clean(
      _after(t, ['search for ', 'search ', 'find ', 'buy ', 'shop for ']) ??
          t.replaceAll(app.toLowerCase(), ''),
    );
    final q = query.isEmpty ? 'item' : query;
    return [
      PlannedStep('open_app', 'Open $app', target: app),
      PlannedStep('wait', 'Wait for $app to load'),
      const PlannedStep('tap_text', 'Tap Search', target: 'Search'),
      PlannedStep('type_text', 'Search for: $q', text: q),
      const PlannedStep('read_screen', 'Read the top results aloud'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Settings (Wi-Fi etc.).
  if (t.contains('settings') || t.contains('wi-fi') || t.contains('wifi')) {
    final target = (t.contains('wi-fi') || t.contains('wifi'))
        ? 'Wi-Fi'
        : _titleCase(
            _clean(_after(t, ['settings ', 'and ', 'then ']) ?? 'Wi-Fi'),
          );
    return [
      const PlannedStep('open_app', 'Open Settings', target: 'Settings'),
      const PlannedStep('wait', 'Wait for Settings to load'),
      PlannedStep(
        'tap_text',
        'Tap ${target.isEmpty ? 'Wi-Fi' : target}',
        target: target.isEmpty ? 'Wi-Fi' : target,
      ),
      const PlannedStep('read_screen', 'Read the screen aloud'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Form fill: "fill the form name: Rehan, city: Hyderabad".
  if (t.contains('form')) {
    final pairs = <(String, String)>[];
    final afterForm = goal.substring(t.indexOf('form') + 4);
    for (final m in RegExp(
      r'([a-z][a-z ]{1,20}):\s*([^,;]+)',
    ).allMatches(afterForm)) {
      final field = m.group(1)!.trim();
      if (field.isEmpty) continue;
      pairs.add((_titleCase(field), m.group(2)!.trim()));
    }
    if (pairs.isEmpty) {
      return const [
        PlannedStep('read_screen', 'Read the form fields aloud'),
        PlannedStep('done', 'Tell me the values, e.g. name: ..., city: ...'),
      ];
    }
    return [
      const PlannedStep('read_screen', 'Read the form fields'),
      for (final (field, value) in pairs) ...[
        PlannedStep('tap_text', 'Tap the $field field', target: field),
        PlannedStep('type_text', 'Type $field: $value', text: value),
      ],
      const PlannedStep(
        'confirm',
        'Confirm before submitting the form',
        target: 'Submit',
        needsConfirm: true,
      ),
      const PlannedStep('read_screen', 'Verify submission'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Web / app search.
  if (t.contains('search') || t.contains('google') || t.contains('youtube')) {
    final app = t.contains('youtube') ? 'YouTube' : 'Chrome';
    var query =
        _after(t, ['search for ', 'search ', 'google ']) ??
        RegExp(r'(.+?)\s+search').firstMatch(t)?.group(1) ??
        '';
    query = _clean(
      query.replaceAll('youtube', '').replaceAll('on', ' '),
    );
    final q = query.isEmpty ? 'search' : query;
    return [
      PlannedStep('open_app', 'Open $app', target: app),
      PlannedStep('wait', 'Wait for $app to load'),
      const PlannedStep('tap_text', 'Tap Search', target: 'Search'),
      PlannedStep('type_text', 'Search for: $q', text: q),
      const PlannedStep('read_screen', 'Read the results aloud'),
      const PlannedStep('done', 'Done'),
    ];
  }

  // Read screen / scroll / back / home.
  if (t.contains('read') && t.contains('screen')) {
    return const [
      PlannedStep('read_screen', 'Read the screen aloud'),
      PlannedStep('done', 'Done'),
    ];
  }
  if (t == 'scroll' || t.contains('scroll down')) {
    return const [
      PlannedStep('scroll', 'Scroll down'),
      PlannedStep('read_screen', 'Read the screen aloud'),
      PlannedStep('done', 'Done'),
    ];
  }
  if (t.contains('go back') || t == 'back') {
    return const [PlannedStep('back', 'Go back'), PlannedStep('done', 'Done')];
  }
  if (t.contains('go home') || t == 'home') {
    return const [PlannedStep('home', 'Go home'), PlannedStep('done', 'Done')];
  }

  // Generic sequence: "tap Search then type shoes".
  if (t.contains('tap') || t.contains('dabao') || t.contains('type')) {
    final steps = <PlannedStep>[];
    for (final part in t.split(RegExp(r'\bthen\b|\bphir\b|\band then\b'))) {
      final p = part.trim();
      if (p.contains('type') || p.contains('likho')) {
        final text = _clean(p.replaceAll('type', '').replaceAll('likho', ''));
        if (text.isNotEmpty) {
          steps.add(PlannedStep('type_text', 'Type: $text', text: text));
        }
      } else if (p.contains('scroll')) {
        steps.add(const PlannedStep('scroll', 'Scroll down'));
      } else if (p.contains('back')) {
        steps.add(const PlannedStep('back', 'Go back'));
      } else {
        final target = _titleCase(_clean(p));
        if (target.isNotEmpty) {
          steps.add(
            PlannedStep(
              'tap_text',
              'Tap $target',
              target: target,
              needsConfirm: needsConfirmLabel(target),
            ),
          );
        }
      }
    }
    if (steps.isNotEmpty) {
      return [...steps, const PlannedStep('done', 'Done')];
    }
  }

  // Open an app.
  if (t.contains('open') || t.contains('kholo')) {
    final name = _titleCase(
      _clean(_after(t, ['open ', 'kholo ']) ?? t),
    );
    final app = name.isEmpty ? 'app' : name;
    return [
      PlannedStep('open_app', 'Open $app', target: app),
      const PlannedStep('wait', 'Wait for the app to load'),
      const PlannedStep('read_screen', 'Read the screen aloud'),
      const PlannedStep('done', 'Done'),
    ];
  }

  return const [];
}

/// Next action from the rules planner. [history] holds one entry per
/// executed step ("action:target:ok" / ":fail"); [screenText] is the
/// perceived accessibility text used for secure-screen takeover.
AgentActionData planNextAction({
  required String goal,
  required String screenText,
  required List<String> history,
}) {
  AgentActionData make(PlannedStep s, String title, String safety) =>
      AgentActionData(
        action: s.action == 'done'
            ? 'done'
            : s.action == 'blocked'
            ? 'blocked'
            : 'agent_rules',
        title: title,
        label: s.label,
        safety: safety,
        spokenText: s.label,
        params:
            '${s.action}|${s.target.replaceAll('|', ' ')}|'
            '${s.text.replaceAll('|', ' ')}|${s.needsConfirm ? 1 : 0}',
      );

  if (goal.trim().isEmpty) {
    return make(
      const PlannedStep('unknown', 'Say or type a task first'),
      'No task yet',
      'NEEDS_INFO',
    );
  }
  if (isBlockedGoal(goal)) {
    return const AgentActionData(
      action: 'blocked',
      title: 'I will not do that',
      label: 'PIN, OTP, password and captcha are yours only',
      safety: 'BLOCKED',
      spokenText:
          'No. I never enter a PIN, OTP, password or captcha, and I '
          'never confirm a payment. You take over for that part.',
      params: 'blocked|||0',
    );
  }
  final screen = screenText.toLowerCase();
  final secure =
      screen.contains('enter pin') ||
      screen.contains('enter otp') ||
      screen.contains('enter password') ||
      screen.contains('captcha');
  if (secure && history.isNotEmpty) {
    return const AgentActionData(
      action: 'takeover',
      title: 'Your turn',
      label: 'Secure screen: you take over, I have stopped',
      safety: 'BLOCKED',
      spokenText:
          'This is a PIN, OTP or password screen. I have stopped. '
          'You take over from here.',
      params: 'takeover|||0',
    );
  }
  final steps = templateSteps(goal);
  if (steps.isEmpty) {
    return make(
      const PlannedStep(
        'unknown',
        'I did not understand. Try: Message Amma on WhatsApp, '
            'or Search for shoes on Amazon',
      ),
      'Task not understood',
      'NEEDS_INFO',
    );
  }
  final index = history.length.clamp(0, steps.length - 1);
  final step = steps[index];
  final safety = step.action == 'confirm' || step.needsConfirm
      ? 'NEEDS_CONFIRM'
      : 'SAFE';
  return make(step, 'Agent task', safety);
}
