import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../client.dart';
import '../services/accessibility_service.dart';
import '../services/agent_executor.dart';
import '../services/agent_history.dart';
import '../services/agent_planner.dart';
import '../services/api_keys.dart';
import '../services/cursor_service.dart';
import '../services/permissions_service.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';

/// Agent page: say or type a task, Kavach runs it on the phone.
/// Loop: perceive accessibility elements -> Gemini (backend) or local
/// rules plan the next action -> cursor executes -> verify -> replan,
/// max 20 steps. STOP anytime; confirm before send/call/pay/delete/
/// submit; PIN/OTP/password/captcha hard-blocked with takeover.
class AgentPage extends StatefulWidget {
  final String? initialCommand;
  final bool autoListen;
  const AgentPage({super.key, this.initialCommand, this.autoListen = false});
  @override
  State<AgentPage> createState() => _AgentPageState();
}

class _AgentPageState extends State<AgentPage> with WidgetsBindingObserver {
  final _controller = TextEditingController();
  final _micKey = GlobalKey<MicButtonState>();
  AgentPlan? _plan;
  final List<String> _log = [];
  String _status = '';
  bool _running = false;
  bool _accessibilityOn = false;
  bool _overlayOn = false;
  bool _micOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
    final initial = widget.initialCommand;
    if (widget.autoListen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (mounted) _micKey.currentState?.startListening();
        });
      });
    }
    if (initial != null && initial.trim().isNotEmpty) {
      _controller.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prepare(initial);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    final a = await accessibilityService.isEnabled();
    final o = await cursorService.canDrawOverlays();
    final mic = await permissionsService.micGranted();
    if (mounted) {
      setState(() {
        _accessibilityOn = a;
        _overlayOn = o;
        _micOn = mic;
      });
    }
  }

  void _onTranscript(String text) {
    if (isStopCommand(text)) {
      _stop();
      return;
    }
    final t = text.trim().toLowerCase();
    // Conversation loop: reply to the plan by voice.
    if (_plan != null && !_running) {
      if (['yes', 'haan', 'ha', 'run', 'do it', 'ok', 'okay'].contains(t)) {
        _run();
        return;
      }
      if (['no', 'nahi', 'nahin', 'cancel'].contains(t)) {
        setState(() => _status = 'Cancelled. Say your next task.');
        say('Cancelled. Say your next task.');
        _listenForReply();
        return;
      }
    }
    _controller.text = text;
    _prepare(text);
    _listenForReply();
  }

  /// After speaking, listen for the user's voice reply (back-and-forth).
  void _listenForReply() {
    if (kIsWeb || !_micOn) return;
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted && !_running) _micKey.currentState?.startListening();
    });
  }

  void _prepare(String rawText) {
    final plan = parseAgentTask(rawText);
    setState(() {
      _plan = plan;
      _status = '';
      _log.clear();
    });
    haptic();
    say(plan.spoken);
  }

  /// Next-action planner: Gemini via the Dart backend first
  /// (perceived elements + history), local rules on any failure.
  Future<AgentStep?> _planNext(
    String goal,
    String screenDescription,
    List<String> history,
  ) async {
    try {
      final res = await client.agent
          .planAgentTask(
            goal,
            screenDescription,
            history.join('|'),
            settings.language,
            appGeminiApiKey: apiKeys.orNull(ApiKeyKind.gemini),
          )
          .timeout(const Duration(seconds: 20));
      return stepFromServerParams(res.params, res.steps);
    } catch (_) {
      return null; // executor falls back to local rules
    }
  }

  Future<bool> _confirmDialog(AgentStep step) async {
    await say(
      '${step.label}. Say yes or haan to continue, no or nahi to stop. Or tap.',
    );
    if (!mounted) return false;
    // Voice confirm: listen for yes/haan/no/nahi alongside the buttons.
    final stt = SpeechToText();
    var voiceDone = false;
    unawaited(() async {
      try {
        if (!await stt.initialize(onError: (_) {}, onStatus: (_) {})) return;
        await stt.listen(
          listenOptions: SpeechListenOptions(
            localeId: settings.language,
            listenFor: const Duration(seconds: 15),
            pauseFor: const Duration(seconds: 3),
          ),
          onResult: (r) {
            final t = r.recognizedWords.trim().toLowerCase();
            final yesWords = ['yes', 'haan', 'ha', 'ok', 'okay', 'do it'];
            final noWords = ['no', 'nahi', 'nahin', 'stop', 'cancel'];
            if (!voiceDone &&
                yesWords.any((w) => t == w || t.startsWith('$w '))) {
              voiceDone = true;
              if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
            } else if (!voiceDone &&
                noWords.any((w) => t == w || t.startsWith('$w '))) {
              voiceDone = true;
              if (mounted) {
                Navigator.of(context, rootNavigator: true).pop(false);
              }
            }
          },
        );
      } catch (_) {}
    }());
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber, size: 56, color: Colors.orange),
        title: Text(step.label, style: const TextStyle(fontSize: 24)),
        content: const Text(
          'This is a final step (send / call / pay / delete / submit). '
          'I continue only if you tap Yes.',
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: KavachColors.danger),
            onPressed: () => Navigator.pop(dialogContext, false),
            icon: const Icon(Icons.cancel, size: 30),
            label: const Text('No, stop', style: TextStyle(fontSize: 20)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: KavachColors.safe),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.check_circle, size: 30),
            label: const Text('Yes, do it', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    voiceDone = true;
    unawaited(stt.stop());
    return yes == true;
  }

  Future<void> _run() async {
    final plan = _plan;
    if (plan == null || !plan.isActionable || _running) return;
    if (_isDesktop) {
      await _runDesktop(plan);
      return;
    }
    // Confirm final steps NOW, while Kavach is on screen. Once the
    // agent is inside another app, a Kavach dialog cannot be seen;
    // a dynamic confirm step later reuses this approval, otherwise
    // the agent brings Kavach forward and asks then.
    final gated = plan.steps
        .where((s) => s.needsConfirm || s.action == AgentAction.confirmGate)
        .toList();
    var preApproved = gated.isEmpty;
    if (gated.isNotEmpty) {
      preApproved = await _confirmDialog(gated.first);
      if (!preApproved) {
        setState(() => _status = 'Cancelled. Nothing done.');
        unawaited(say('Cancelled. Nothing done.'));
        await agentHistory.add(
          AgentHistoryEntry(
            goal: plan.goal,
            status: 'stopped',
            steps: 0,
            result: 'Cancelled at confirm',
            at: DateTime.now(),
          ),
        );
        return;
      }
    }
    setState(() {
      _running = true;
      _status = 'Agent running. Press STOP to stop me.';
      _log.clear();
    });
    final result = await agentExecutor.run(
      plan.goal,
      planNext: _planNext,
      onProgress: (p) {
        if (!mounted) return;
        setState(() {
          _status = p.message;
          if (p.state == AgentStepState.done ||
              p.state == AgentStepState.failed) {
            _log.add('${p.index + 1}. ${p.message}');
          }
        });
      },
      confirm: (step) async {
        if (preApproved) return true;
        // Dynamic confirm (Gemini-planned): come back to Kavach, ask.
        await accessibilityService.openApp('Kavach');
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (!mounted) return false;
        return _confirmDialog(step);
      },
    );
    await agentHistory.add(
      AgentHistoryEntry(
        goal: plan.goal,
        status: result.status,
        steps: result.steps,
        result: result.message,
        at: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _status = '${result.message} Say your next task.';
    });
    unawaited(_checkPermissions());
    unawaited(say('Say your next task.'));
    _listenForReply();
  }

  bool get _isDesktop =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;

  /// Desktop (DeskPilot-style) execution: open the right site/app
  /// ready-filled, log every step, speak progress. A browser/Flutter
  /// desktop app cannot move the OS mouse or tap other programs;
  /// full cursor control stays on Android Accessibility.
  Future<void> _runDesktop(AgentPlan plan) async {
    final goal = plan.goal.toLowerCase();
    void log(String line) {
      if (mounted) {
        setState(() {
          _log.add(line);
          _status = line;
        });
      }
    }

    setState(() {
      _running = true;
      _log.clear();
    });
    log('Task: ${plan.goal}');
    for (final step in plan.steps) {
      log(step.label);
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    Uri? uri;
    String done = 'Done. Say your next task.';
    if (goal.contains('whatsapp')) {
      uri = Uri.parse('https://web.whatsapp.com/');
      done =
          'WhatsApp Web opened. Pick the chat, message is ready in the plan.';
    } else if (goal.contains('direction') || goal.contains('maps')) {
      final q = Uri.encodeComponent(plan.goal);
      uri = Uri.parse('https://www.google.com/maps/search/$q');
      done = 'Maps opened with your place.';
    } else if (goal.contains('youtube')) {
      final q = Uri.encodeComponent(plan.goal.replaceAll('youtube', ''));
      uri = Uri.parse('https://www.youtube.com/results?search_query=$q');
      done = 'YouTube search opened.';
    } else if (goal.contains('amazon') || goal.contains('shopping')) {
      final q = Uri.encodeComponent(plan.goal);
      uri = Uri.parse('https://www.amazon.in/s?k=$q');
      done = 'Amazon search opened. I never place the order or pay.';
    } else if (goal.contains('mail') || goal.contains('gmail')) {
      uri = Uri.parse('https://mail.google.com/');
      done = 'Gmail opened.';
    } else if (goal.contains('call')) {
      final num = RegExp(r'(\+?\d[\d ]{6,}\d)').firstMatch(goal)?.group(1);
      if (num != null) uri = Uri.parse('tel:${num.replaceAll(' ', '')}');
      done = 'Dialer opened. You press call.';
    } else if (goal.contains('search') || goal.contains('google')) {
      final q = Uri.encodeComponent(
        plan.goal
            .replaceAll(
              RegExp(r'search for|search|google', caseSensitive: false),
              '',
            )
            .trim(),
      );
      uri = Uri.parse('https://www.google.com/search?q=$q');
      done = 'Search opened in your browser.';
    }
    if (uri != null) {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      log(ok ? 'Opened: $uri' : 'Could not open: $uri');
    } else {
      log(
        'Desktop note: I open sites/apps ready-filled here. '
        'Full mouse/cursor control of other programs needs the '
        'Android app Accessibility, or DeskPilot on Windows.',
      );
    }
    await agentHistory.add(
      AgentHistoryEntry(
        goal: plan.goal,
        status: 'done',
        steps: plan.steps.length,
        result: done,
        at: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _status = done;
    });
    unawaited(say(done));
  }

  void _stop() {
    agentExecutor.stop();
    cursorService.hide();
    setState(() {
      _running = false;
      _status = 'STOP. Agent stopped, cursor hidden.';
    });
    haptic(true);
    say('Stopped. Nothing more done.');
  }

  Widget _permissionCard() {
    Widget row(bool on, String label, String sub, VoidCallback open) {
      return Row(
        children: [
          Icon(
            on ? Icons.check_circle : Icons.cancel,
            size: 34,
            color: on ? KavachColors.safe : KavachColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(sub, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
          if (!on) FilledButton(onPressed: open, child: const Text('Turn ON')),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: KavachColors.teal, width: 1.5),
        boxShadow: KavachColors.softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Phone control setup — 3 permissions',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          row(
            _accessibilityOn,
            'Accessibility ${_accessibilityOn ? 'ON' : 'OFF'}',
            'Read screen, tap, type, scroll in other apps',
            () async {
              await accessibilityService.openSettings();
              unawaited(_checkPermissions());
            },
          ),
          const SizedBox(height: 12),
          row(
            _overlayOn,
            'Floating cursor ${_overlayOn ? 'ON' : 'OFF'}',
            'Display over other apps: you see the cursor move',
            () async {
              await cursorService.openOverlaySettings();
              unawaited(_checkPermissions());
            },
          ),
          const SizedBox(height: 12),
          row(
            _micOn,
            'Microphone ${_micOn ? 'ON' : 'OFF'}',
            'Talk: speak your task',
            () async {
              await permissionsService.requestMic();
            },
          ),
          TextButton.icon(
            onPressed: _checkPermissions,
            icon: const Icon(Icons.refresh),
            label: const Text('Check permissions'),
          ),
        ],
      ),
    );
  }

  Widget _planCard(AgentPlan plan) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: KavachColors.mint, width: 2),
        boxShadow: KavachColors.softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            plan.title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Safety: ${plan.safety}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: KavachColors.teal,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < plan.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.radio_button_unchecked,
                    size: 28,
                    color: KavachColors.teal,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${i + 1}. ${plan.steps[i].label}',
                      style: const TextStyle(fontSize: 18, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          if (plan.isActionable && !_running) ...[
            const SizedBox(height: 10),
            BigButton(
              icon: Icons.smart_toy,
              label: 'Run Agent',
              sub: 'cursor moves, I speak each step, STOP anytime',
              color: KavachColors.teal,
              onTap: _run,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return PageScaffold(
      title: 'Voice Agent',
      helpText:
          'Type or speak a command, press Run. I show every step in '
          'the live log and speak progress. Press STOP anytime. '
          'I confirm before send, call, pay, delete or submit, and '
          'I never enter PIN, OTP or password.',
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Command',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _controller,
                  minLines: 2,
                  maxLines: 3,
                  style: const TextStyle(fontSize: 20),
                  decoration: const InputDecoration(
                    hintText:
                        'Type a task: Search for weather today / '
                        'Message Amma on WhatsApp...',
                  ),
                  onSubmitted: (v) {
                    _prepare(v);
                    _run();
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 64,
                        child: FilledButton.icon(
                          onPressed: _running
                              ? null
                              : () {
                                  _prepare(_controller.text);
                                  _run();
                                },
                          icon: const Icon(Icons.play_arrow, size: 30),
                          label: const Text(
                            'Run',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 64,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: KavachColors.danger,
                          ),
                          onPressed: _stop,
                          icon: const Icon(Icons.stop_circle, size: 30),
                          label: const Text(
                            'STOP',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: MicButton(
                    key: _micKey,
                    size: 130,
                    onTranscript: _onTranscript,
                  ),
                ),
                const SizedBox(height: 18),
                _ApiKeyBox(),
                const SizedBox(height: 18),
                const Text(
                  'Live log',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 220,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101820),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: SingleChildScrollView(
                    reverse: true,
                    child: Text(
                      [
                        if (_status.isNotEmpty) _status,
                        ..._log,
                        if (_log.isEmpty && _status.isEmpty)
                          'Ready. Type or speak a command, press Run.',
                      ].join('\n'),
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.45,
                        color: Color(0xFFB7F0C8),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                if (plan != null) ...[
                  const SizedBox(height: 18),
                  _planCard(plan),
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, command) in taskTemplates)
                      ActionChip(
                        avatar: const Icon(Icons.play_arrow, size: 18),
                        label: Text(
                          label,
                          style: const TextStyle(fontSize: 16),
                        ),
                        onPressed: () {
                          _controller.text = command;
                          _prepare(command);
                        },
                      ),
                  ],
                ),
                if (!_isDesktop) ...[
                  const SizedBox(height: 18),
                  _permissionCard(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// DeskPilot-style API key box: paste, Save, stored securely.
class _ApiKeyBox extends StatefulWidget {
  @override
  State<_ApiKeyBox> createState() => _ApiKeyBoxState();
}

class _ApiKeyBoxState extends State<_ApiKeyBox> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_controller.text.trim().isEmpty) return;
    await apiKeys.save(ApiKeyKind.gemini, _controller.text);
    _controller.clear();
    if (mounted) setState(() {});
    unawaited(say('API key saved.'));
  }

  @override
  Widget build(BuildContext context) {
    final saved = apiKeys.has(ApiKeyKind.gemini);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            obscureText: true,
            decoration: InputDecoration(
              hintText: saved ? 'API Key saved' : 'API Key',
              prefixIcon: const Icon(Icons.key_outlined),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: _save,
            child: const Text('Save', style: TextStyle(fontSize: 18)),
          ),
        ),
      ],
    );
  }
}
