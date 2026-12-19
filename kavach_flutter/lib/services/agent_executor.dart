import 'dart:async';

import 'package:url_launcher/url_launcher.dart';

import 'accessibility_service.dart';
import 'agent_planner.dart';
import 'cursor_service.dart';
import 'element_matcher.dart';
import 'settings.dart';
import 'voice_service.dart';

enum AgentStepState { pending, running, done, failed, skipped }

class AgentProgress {
  final int index;
  final AgentStepState state;
  final String message;
  const AgentProgress(this.index, this.state, this.message);
}

class AgentRunResult {
  final String status; // done | stopped | failed | blocked | takeover
  final String message;
  final int steps;
  const AgentRunResult(this.status, this.message, this.steps);
}

/// Plans ONE next action from the perceived screen + history.
/// Returns null to use the local rules fallback.
typedef PlanNext =
    Future<AgentStep?> Function(
      String goal,
      String screenDescription,
      List<String> history,
    );

/// The agent loop (Mobilerun/DroidRun pattern, implemented here):
/// perceive accessibility elements (bounds + text + description)
/// -> plan next action JSON (Gemini via backend, local rules fallback)
/// -> cursor move + execute -> verify screen changed -> replan,
/// until done, takeover, STOP, or [maxSteps].
///
/// Safety: confirm gate before send/call/pay/delete/submit/order,
/// PIN/OTP/password/captcha hard block with human takeover, STOP
/// anytime, spoken progress at every step.
class AgentExecutor {
  bool _stopped = false;
  static const maxSteps = 20;
  static const stepTimeout = Duration(seconds: 25);

  void stop() => _stopped = true;
  bool get stopped => _stopped;

  Future<AgentRunResult> run(
    String goal, {
    required PlanNext planNext,
    required void Function(AgentProgress) onProgress,
    required Future<bool> Function(AgentStep step) confirm,
  }) async {
    _stopped = false;
    if (isBlockedGoal(goal)) {
      final plan = parseAgentTask(goal);
      await say(plan.spoken);
      return AgentRunResult('blocked', plan.spoken, 0);
    }
    if (!await accessibilityService.isEnabled()) {
      // Honest fallback: open the target app if we can, say what is
      // missing. Never pretend taps happened.
      var opened = false;
      for (final s in templateSteps(goal)) {
        if (s.action == AgentAction.openApp && (s.target ?? '').isNotEmpty) {
          opened = await _openKnownApp(s.target!) || opened;
          break;
        }
      }
      final msg = opened
          ? 'I opened the app. For me to tap and type inside it, turn '
                'Kavach ON in Accessibility Settings, then run the task again.'
          : 'Phone control needs Accessibility. Turn Kavach ON in '
                'Accessibility Settings, then run the task again. '
                'On web I cannot tap inside other apps.';
      await say(msg);
      return AgentRunResult('failed', msg, 0);
    }

    final history = <String>[];
    var consecutiveFailures = 0;
    for (var i = 0; i < maxSteps; i++) {
      if (_stopped) return _finish('stopped', 'Stopped. Nothing more done.', i);
      // Perceive.
      if (await cursorService.isSecureScreen()) {
        await cursorService.hide();
        const msg =
            'This is a PIN, OTP or password screen. I have stopped. '
            'You take over from here.';
        await say(msg);
        return AgentRunResult('takeover', msg, i);
      }
      final elements = (await accessibilityService.readElements())
          .map(ScreenElement.fromMap)
          .toList();
      final screenText = await accessibilityService.readScreen();
      final description = elements.isEmpty
          ? screenText
          : elements.map((e) => e.describe()).join('\n');
      // Plan next action.
      AgentStep step;
      try {
        step =
            await planNext(goal, description, List.of(history)).timeout(
              stepTimeout,
            ) ??
            nextLocalStep(goal, history.length);
      } catch (_) {
        step = nextLocalStep(goal, history.length);
      }
      if (_stopped) return _finish('stopped', 'Stopped. Nothing more done.', i);
      switch (step.action) {
        case AgentAction.done:
          return _finish('done', 'Task complete. ${step.label}', i);
        case AgentAction.blocked:
          await say(step.label);
          return AgentRunResult('blocked', step.label, i);
        case AgentAction.takeover:
          await cursorService.hide();
          await say(step.label);
          return AgentRunResult('takeover', step.label, i);
        case AgentAction.unknown:
          final msg =
              'I could not plan the next step. Screen shows: '
              '${screenText.isEmpty ? 'nothing readable' : screenText}. '
              'Tell me what to tap, or press STOP.';
          await say(msg);
          return AgentRunResult('failed', msg, i);
        default:
          break;
      }
      onProgress(AgentProgress(i, AgentStepState.running, step.label));
      await say(
        step.label.length > 140 ? step.label.substring(0, 140) : step.label,
      );
      // Confirm gate before anything final.
      if (step.action == AgentAction.confirmGate || step.needsConfirm) {
        final yes = await confirm(step);
        if (!yes || _stopped) {
          return _finish('stopped', 'Cancelled at confirm. Nothing sent.', i);
        }
      }
      final before = screenText;
      bool ok;
      try {
        ok = await _execute(step).timeout(stepTimeout);
      } on TimeoutException {
        ok = false;
      }
      if (_stopped) return _finish('stopped', 'Stopped. Nothing more done.', i);
      // Verify: did the screen change as expected?
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final after = await accessibilityService.readScreen();
      final changed = after != before;
      final verified =
          ok &&
          (changed ||
              step.action == AgentAction.wait ||
              step.action == AgentAction.readScreen ||
              step.action == AgentAction.typeText ||
              step.action == AgentAction.scroll ||
              step.action == AgentAction.scrollUp);
      history.add(
        '${step.wireName}:${step.target ?? step.text ?? ''}:'
        '${ok ? 'ok' : 'fail'}${changed ? ':changed' : ''}',
      );
      onProgress(
        AgentProgress(
          i,
          ok ? AgentStepState.done : AgentStepState.failed,
          ok
              ? (verified ? step.label : '${step.label} (screen unchanged)')
              : '${step.label} — failed, replanning',
        ),
      );
      if (ok) {
        consecutiveFailures = 0;
      } else if (++consecutiveFailures >= 2) {
        final msg =
            'Step failed twice: ${step.label}. Screen shows: '
            '${after.isEmpty ? 'nothing readable' : after}. '
            'You take over, or tell me what to tap.';
        await say(msg);
        return AgentRunResult('failed', msg, i + 1);
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return _finish(
      'failed',
      'Stopped after $maxSteps steps. The task may be partly done; '
          'check the screen.',
      maxSteps,
    );
  }

  Future<AgentRunResult> _finish(String status, String msg, int steps) async {
    await cursorService.hide();
    await say(msg);
    return AgentRunResult(status, msg, steps);
  }

  Future<bool> _execute(AgentStep step) async {
    if (await cursorService.isSecureScreen()) {
      await cursorService.hide();
      _stopped = true;
      return false;
    }
    switch (step.action) {
      case AgentAction.openApp:
        if (await accessibilityService.openApp(step.target ?? '')) {
          return true;
        }
        return _openKnownApp(step.target ?? '');
      case AgentAction.wait:
        await Future<void>.delayed(const Duration(milliseconds: 1400));
        return true;
      case AgentAction.tapText:
        return _tapDirect(step.target ?? '');
      case AgentAction.confirmGate:
        // Confirm already approved by the user; tap the gated target.
        return _tapDirect(step.target ?? 'Send');
      case AgentAction.typeText:
        if (await accessibilityService.typeText(step.text ?? '')) return true;
        for (final box in ['Message', 'Type a message', 'Search', 'Type']) {
          if (await accessibilityService.tapText(box, withCursor: false)) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            if (await accessibilityService.typeText(step.text ?? '')) {
              return true;
            }
          }
        }
        return false;
      case AgentAction.scroll:
        return accessibilityService.scroll();
      case AgentAction.scrollUp:
        return accessibilityService.scrollUp();
      case AgentAction.back:
        return accessibilityService.back();
      case AgentAction.home:
        return accessibilityService.home();
      case AgentAction.readScreen:
        final text = await accessibilityService.readScreen();
        await say(
          text.isEmpty
              ? 'Nothing readable on screen.'
              : 'On screen: '
                    '${text.length > 500 ? text.substring(0, 500) : text}',
        );
        return true;
      case AgentAction.done:
      case AgentAction.blocked:
      case AgentAction.takeover:
      case AgentAction.unknown:
        return false;
    }
  }

  /// Perceive -> fuzzy-match exact element -> cursor to its bounds
  /// centre -> tap -> re-perceive verify. Scroll-searches for
  /// off-screen elements. Never taps blind coordinates.
  Future<bool> _tapDirect(String target) async {
    if (target.isEmpty) return false;
    for (var attempt = 0; attempt < 4; attempt++) {
      if (_stopped) return false;
      final before = await accessibilityService.readScreen();
      final elements = (await accessibilityService.readElements())
          .map(ScreenElement.fromMap)
          .toList();
      final element = bestElement(target, elements);
      if (element == null) {
        if (attempt < 3 && await accessibilityService.scroll()) {
          await Future<void>.delayed(const Duration(milliseconds: 800));
          continue;
        }
        final status = await cursorService.tapTextWithCursor(target);
        return status.contains('tapped.');
      }
      if (settings.cursorEnabled) {
        await cursorService.moveTo(element.x, element.y);
      }
      final tapped = await accessibilityService.tapText(
        element.label,
        withCursor: false,
      );
      if (!tapped) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
        continue;
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await cursorService.hide();
      final after = await accessibilityService.readScreen();
      if (after != before ||
          bestElement(
                target,
                (await accessibilityService.readElements())
                    .map(ScreenElement.fromMap)
                    .toList(),
              ) ==
              null) {
        await say('"${element.label}" tapped.');
        return true;
      }
      if (attempt >= 2) {
        await say('"${element.label}" tapped, but the screen did not change.');
        return false;
      }
      await accessibilityService.scroll();
      await Future<void>.delayed(const Duration(milliseconds: 800));
    }
    return false;
  }
}

final agentExecutor = AgentExecutor();

/// Open a well-known app by scheme, no permission needed (fallback).
Future<bool> _openKnownApp(String name) async {
  final n = name.toLowerCase();
  final uri = n.contains('whatsapp')
      ? Uri.parse('https://wa.me/')
      : n.contains('map')
      ? Uri.parse('https://maps.google.com')
      : n.contains('youtube')
      ? Uri.parse('https://www.youtube.com')
      : n.contains('gmail') || n.contains('mail')
      ? Uri.parse('mailto:')
      : n.contains('phone') || n.contains('call')
      ? Uri.parse('tel:')
      : n.contains('chrome') || n.contains('browser')
      ? Uri.parse('https://www.google.com')
      : n.contains('amazon')
      ? Uri.parse('https://www.amazon.in')
      : n.contains('setting')
      ? Uri.parse('app-settings:')
      : null;
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
