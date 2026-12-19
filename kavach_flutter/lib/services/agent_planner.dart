/// Local agent planner (offline fallback + plan preview).
///
/// Loop pattern, implemented here: perceive accessibility elements ->
/// plan ONE next action -> cursor executes -> verify screen -> replan,
/// until done or 20 steps. Inspired by Mobilerun/DroidRun and
/// Open-AutoGLM's action set + human takeover (see README; no code
/// copied). When the backend is reachable, Gemini plans each next
/// action instead (see AgentPage); this file is the fallback and the
/// preview shown before running.
///
/// Safety is hard: PIN/OTP/password/captcha/payment-confirm are never
/// planned. Send/call/pay/delete/submit/order need explicit confirm.
library;

enum AgentAction {
  openApp,
  tapText,
  typeText,
  scroll,
  scrollUp,
  back,
  home,
  wait,
  readScreen,
  confirmGate,
  done,
  blocked,
  takeover,
  unknown,
}

class AgentStep {
  final AgentAction action;
  final String label;
  final String? target;
  final String? text;
  final bool needsConfirm;
  const AgentStep(
    this.action,
    this.label, {
    this.target,
    this.text,
    this.needsConfirm = false,
  });

  /// Wire name used in history entries and server params.
  String get wireName => switch (action) {
    AgentAction.openApp => 'open_app',
    AgentAction.tapText => 'tap_text',
    AgentAction.typeText => 'type_text',
    AgentAction.scroll => 'scroll',
    AgentAction.scrollUp => 'scroll_up',
    AgentAction.back => 'back',
    AgentAction.home => 'home',
    AgentAction.wait => 'wait',
    AgentAction.readScreen => 'read_screen',
    AgentAction.confirmGate => 'confirm',
    AgentAction.done => 'done',
    AgentAction.blocked => 'blocked',
    AgentAction.takeover => 'takeover',
    AgentAction.unknown => 'unknown',
  };
}

class AgentPlan {
  final String goal;
  final String title;
  final List<AgentStep> steps;
  final String safety; // SAFE | NEEDS_CONFIRM | BLOCKED | NEEDS_INFO
  final String spoken;
  const AgentPlan({
    required this.goal,
    required this.title,
    required this.steps,
    required this.safety,
    required this.spoken,
  });
  bool get isBlocked => safety == 'BLOCKED';
  bool get isActionable => steps.isNotEmpty && !isBlocked;
}

/// Task template chips shown on the Agent page: (label, command).
const taskTemplates = <(String, String)>[
  ('WhatsApp message', 'Message Amma on WhatsApp: I am coming home'),
  ('Call someone', 'Call Amma'),
  ('Maps directions', 'Directions to Charminar'),
  ('Web search', 'Search for weather today'),
  ('Settings Wi-Fi', 'Open Settings and tap Wi-Fi'),
  ('Shopping search', 'Search for shoes on Amazon'),
  ('Fill a form', 'Fill the form name: Rehan, city: Hyderabad'),
];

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

bool isStopCommand(String raw) {
  final t = raw.trim().toLowerCase();
  return const [
    'stop',
    'ruko',
    'ruk jao',
    'cancel',
    'band karo',
    'mat karo',
    'bas karo',
  ].any((w) => t == w || t.startsWith('$w '));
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
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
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

/// Deterministic template sequence for a goal (preview + fallback).
List<AgentStep> templateSteps(String raw) {
  final goal = raw.trim();
  final t = goal.toLowerCase();

  if (t.contains('reminder') || t.contains('alarm') || t.contains('medicine')) {
    return const [
      AgentStep(AgentAction.openApp, 'Open Clock', target: 'Clock'),
      AgentStep(AgentAction.wait, 'Wait for Clock to load'),
      AgentStep(AgentAction.tapText, 'Tap Alarm', target: 'Alarm'),
      AgentStep(AgentAction.tapText, 'Tap add alarm', target: 'Add alarm'),
      AgentStep(AgentAction.readScreen, 'Read the alarm time aloud'),
      AgentStep(
        AgentAction.confirmGate,
        'Confirm before saving the medicine reminder',
        target: 'Save',
        needsConfirm: true,
      ),
      AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (t.contains('whatsapp')) {
    final contact =
        RegExp(r'(?:message|msg|text)\s+([a-z]{2,})').firstMatch(t)?.group(1) ??
        RegExp(r'([a-z]{2,})\s+ko').firstMatch(t)?.group(1) ??
        'Amma';
    final name = _titleCase(contact);
    var message =
        _after(goal, [':', 'say ', 'saying ', 'bolo ', 'likho ']) ?? '';
    if (message.toLowerCase().startsWith('message')) message = '';
    message = message.trim().isEmpty ? 'Hello' : message.trim();
    return [
      const AgentStep(AgentAction.openApp, 'Open WhatsApp', target: 'WhatsApp'),
      const AgentStep(AgentAction.wait, 'Wait for WhatsApp to load'),
      AgentStep(AgentAction.tapText, 'Open chat with $name', target: name),
      AgentStep(AgentAction.typeText, 'Type message: $message', text: message),
      const AgentStep(
        AgentAction.confirmGate,
        'Confirm before sending the message',
        target: 'Send',
        needsConfirm: true,
      ),
      const AgentStep(AgentAction.readScreen, 'Verify the message was sent'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (RegExp(r'\b(call|phone karo|dial)\b').hasMatch(t)) {
    final number = RegExp(r'(\+?\d[\d ]{6,}\d)').firstMatch(t)?.group(1);
    final who = _clean(
      _after(t, ['call ', 'dial ']) ?? '',
    ).replaceAll(RegExp(r'\b(on|to)\b.*$'), '').trim();
    final name = number ?? _titleCase(who.isEmpty ? 'contact' : who);
    return [
      const AgentStep(AgentAction.openApp, 'Open Phone', target: 'Phone'),
      const AgentStep(AgentAction.wait, 'Wait for Phone to load'),
      if (number != null)
        AgentStep(AgentAction.typeText, 'Type number $number', text: number)
      else
        AgentStep(AgentAction.tapText, 'Open $name', target: name),
      AgentStep(
        AgentAction.confirmGate,
        'Confirm before calling $name',
        target: 'Call',
        needsConfirm: true,
      ),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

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
      const AgentStep(AgentAction.openApp, 'Open Maps', target: 'Maps'),
      const AgentStep(AgentAction.wait, 'Wait for Maps to load'),
      const AgentStep(AgentAction.tapText, 'Tap Search', target: 'Search'),
      AgentStep(AgentAction.typeText, 'Type destination: $place', text: place),
      AgentStep(AgentAction.tapText, 'Open $place result', target: place),
      const AgentStep(
        AgentAction.tapText,
        'Tap Directions',
        target: 'Directions',
      ),
      const AgentStep(AgentAction.readScreen, 'Read the route aloud'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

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
      AgentStep(AgentAction.openApp, 'Open $app', target: app),
      AgentStep(AgentAction.wait, 'Wait for $app to load'),
      const AgentStep(AgentAction.tapText, 'Tap Search', target: 'Search'),
      AgentStep(AgentAction.typeText, 'Search for: $q', text: q),
      const AgentStep(AgentAction.readScreen, 'Read the top results aloud'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (t.contains('settings') || t.contains('wi-fi') || t.contains('wifi')) {
    final target = (t.contains('wi-fi') || t.contains('wifi'))
        ? 'Wi-Fi'
        : _titleCase(
            _clean(_after(t, ['settings ', 'and ', 'then ']) ?? 'Wi-Fi'),
          );
    return [
      const AgentStep(AgentAction.openApp, 'Open Settings', target: 'Settings'),
      const AgentStep(AgentAction.wait, 'Wait for Settings to load'),
      AgentStep(
        AgentAction.tapText,
        'Tap ${target.isEmpty ? 'Wi-Fi' : target}',
        target: target.isEmpty ? 'Wi-Fi' : target,
      ),
      const AgentStep(AgentAction.readScreen, 'Read the screen aloud'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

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
        AgentStep(AgentAction.readScreen, 'Read the form fields aloud'),
        AgentStep(
          AgentAction.done,
          'Tell me the values, e.g. name: ..., city: ...',
        ),
      ];
    }
    return [
      const AgentStep(AgentAction.readScreen, 'Read the form fields'),
      for (final (field, value) in pairs) ...[
        AgentStep(AgentAction.tapText, 'Tap the $field field', target: field),
        AgentStep(AgentAction.typeText, 'Type $field: $value', text: value),
      ],
      const AgentStep(
        AgentAction.confirmGate,
        'Confirm before submitting the form',
        target: 'Submit',
        needsConfirm: true,
      ),
      const AgentStep(AgentAction.readScreen, 'Verify submission'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (t.contains('search') || t.contains('google') || t.contains('youtube')) {
    final app = t.contains('youtube') ? 'YouTube' : 'Chrome';
    var query =
        _after(t, ['search for ', 'search ', 'google ']) ??
        RegExp(r'(.+?)\s+search').firstMatch(t)?.group(1) ??
        '';
    query = _clean(query.replaceAll('youtube', '').replaceAll('on', ' '));
    final q = query.isEmpty ? 'search' : query;
    return [
      AgentStep(AgentAction.openApp, 'Open $app', target: app),
      AgentStep(AgentAction.wait, 'Wait for $app to load'),
      const AgentStep(AgentAction.tapText, 'Tap Search', target: 'Search'),
      AgentStep(AgentAction.typeText, 'Search for: $q', text: q),
      const AgentStep(AgentAction.readScreen, 'Read the results aloud'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (t.contains('read') && t.contains('screen')) {
    return const [
      AgentStep(AgentAction.readScreen, 'Read the screen aloud'),
      AgentStep(AgentAction.done, 'Done'),
    ];
  }
  if (t == 'scroll' || t.contains('scroll down')) {
    return const [
      AgentStep(AgentAction.scroll, 'Scroll down'),
      AgentStep(AgentAction.readScreen, 'Read the screen aloud'),
      AgentStep(AgentAction.done, 'Done'),
    ];
  }
  if (t.contains('go back') || t == 'back') {
    return const [
      AgentStep(AgentAction.back, 'Go back'),
      AgentStep(AgentAction.done, 'Done'),
    ];
  }
  if (t.contains('go home') || t == 'home') {
    return const [
      AgentStep(AgentAction.home, 'Go home'),
      AgentStep(AgentAction.done, 'Done'),
    ];
  }

  if (t.contains('tap') || t.contains('dabao') || t.contains('type')) {
    final steps = <AgentStep>[];
    for (final part in t.split(RegExp(r'\bthen\b|\bphir\b|\band then\b'))) {
      final p = part.trim();
      if (p.contains('type') || p.contains('likho')) {
        final text = _clean(p.replaceAll('type', '').replaceAll('likho', ''));
        if (text.isNotEmpty) {
          steps.add(AgentStep(AgentAction.typeText, 'Type: $text', text: text));
        }
      } else if (p.contains('scroll')) {
        steps.add(const AgentStep(AgentAction.scroll, 'Scroll down'));
      } else if (p.contains('back')) {
        steps.add(const AgentStep(AgentAction.back, 'Go back'));
      } else {
        final target = _titleCase(_clean(p));
        if (target.isNotEmpty) {
          steps.add(
            AgentStep(
              AgentAction.tapText,
              'Tap $target',
              target: target,
              needsConfirm: needsConfirmLabel(target),
            ),
          );
        }
      }
    }
    if (steps.isNotEmpty) {
      return [...steps, const AgentStep(AgentAction.done, 'Done')];
    }
  }

  if (t.contains('open') || t.contains('kholo')) {
    final name = _titleCase(_clean(_after(t, ['open ', 'kholo ']) ?? t));
    final app = name.isEmpty ? 'app' : name;
    return [
      AgentStep(AgentAction.openApp, 'Open $app', target: app),
      const AgentStep(AgentAction.wait, 'Wait for the app to load'),
      const AgentStep(AgentAction.readScreen, 'Read the screen aloud'),
      const AgentStep(AgentAction.done, 'Done'),
    ];
  }

  return const [];
}

/// Preview plan for the UI (steps the loop will roughly follow).
AgentPlan parseAgentTask(String raw) {
  final goal = raw.trim();
  if (goal.isEmpty) {
    return AgentPlan(
      goal: goal,
      title: 'Say a task',
      steps: const [],
      safety: 'NEEDS_INFO',
      spoken: 'Say what to do. For example: Message Amma on WhatsApp.',
    );
  }
  if (isBlockedGoal(goal)) {
    return AgentPlan(
      goal: goal,
      title: 'I will not do that',
      steps: const [
        AgentStep(AgentAction.blocked, 'PIN, OTP and password are yours only'),
        AgentStep(AgentAction.blocked, 'I never solve a captcha or pay'),
      ],
      safety: 'BLOCKED',
      spoken:
          'No. I never enter a PIN, OTP, password or captcha, and I '
          'never confirm a payment. You take over for that part.',
    );
  }
  if (isStopCommand(goal)) {
    return AgentPlan(
      goal: goal,
      title: 'Stopped',
      steps: const [],
      safety: 'SAFE',
      spoken: 'Stopped. Nothing done.',
    );
  }
  final steps = templateSteps(goal);
  if (steps.isEmpty) {
    return AgentPlan(
      goal: goal,
      title: 'Task not understood',
      steps: const [],
      safety: 'NEEDS_INFO',
      spoken:
          'I did not understand. Try: Message Amma on WhatsApp, '
          'Directions to Charminar, or Search for shoes on Amazon. '
          'With a Gemini key and the server running, I can plan '
          'free-form tasks too.',
    );
  }
  final confirm = steps.any((s) => s.needsConfirm);
  return AgentPlan(
    goal: goal,
    title: 'Agent task',
    steps: steps,
    safety: confirm ? 'NEEDS_CONFIRM' : 'SAFE',
    spoken:
        '${steps.map((s) => s.label).join('. ')}. '
        'Press STOP anytime to stop me.',
  );
}

/// Local fallback next action: template step at [historyLength].
AgentStep nextLocalStep(String goal, int historyLength) {
  if (isBlockedGoal(goal)) {
    return const AgentStep(
      AgentAction.blocked,
      'PIN, OTP, password and captcha are yours only',
    );
  }
  final steps = templateSteps(goal);
  if (steps.isEmpty) {
    return const AgentStep(AgentAction.unknown, 'Task not understood');
  }
  return steps[historyLength.clamp(0, steps.length - 1)];
}

/// Parses backend params `action|target|text|needsConfirm`.
AgentStep? stepFromServerParams(String params, String label) {
  final parts = params.split('|');
  if (parts.length < 4) return null;
  final action = switch (parts[0].trim()) {
    'open_app' => AgentAction.openApp,
    'tap_text' => AgentAction.tapText,
    'type_text' => AgentAction.typeText,
    'scroll' => AgentAction.scroll,
    'scroll_up' => AgentAction.scrollUp,
    'back' => AgentAction.back,
    'home' => AgentAction.home,
    'wait' => AgentAction.wait,
    'read_screen' => AgentAction.readScreen,
    'confirm' => AgentAction.confirmGate,
    'done' => AgentAction.done,
    'blocked' => AgentAction.blocked,
    'takeover' => AgentAction.takeover,
    _ => AgentAction.unknown,
  };
  if (action == AgentAction.unknown) return null;
  final target = parts[1].trim();
  final text = parts[2].trim();
  // Defence in depth: never execute a secret-typing step, even if a
  // planner (model or server) somehow produced one.
  final blob = '$target $text $label'.toLowerCase();
  if (action != AgentAction.takeover &&
      action != AgentAction.blocked &&
      (blob.contains('pin') ||
          blob.contains('otp') ||
          blob.contains('password') ||
          blob.contains('captcha'))) {
    return const AgentStep(
      AgentAction.takeover,
      'Secure step blocked. You take over.',
    );
  }
  return AgentStep(
    action,
    label.trim().isEmpty ? parts[0] : label.trim(),
    target: target.isEmpty ? null : target,
    text: text.isEmpty ? null : text,
    needsConfirm: parts[3].trim() == '1' || needsConfirmLabel(target),
  );
}
