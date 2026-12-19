import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/agent_history.dart';
import '../services/api_keys.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import 'scan_page.dart';
import 'tile_pages.dart';

/// Home, exactly like the user's design: cream background, shield
/// logo + Kavach + EN pill, pale-teal Voice Agent card with mic and
/// API Key Save, 2x2 white tiles, big red SOS button.
class HomePage extends StatefulWidget {
  final VoidCallback onTalk;
  final void Function(String command) onTask;
  const HomePage({super.key, required this.onTalk, required this.onTask});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const cream = Color(0xFFF7F4EC);
  static const ink = Color(0xFF1F2933);
  static const teal = Color(0xFF0B6B6B);
  static const paleTeal = Color(0xFFDCE8E8);
  static const pill = Color(0xFFDDE6E6);

  final _keyController = TextEditingController();
  Timer? _sosTimer;
  int _sosCount = 0;
  bool _keySaved = false;

  @override
  void initState() {
    super.initState();
    _keySaved = apiKeys.has(ApiKeyKind.gemini);
  }

  @override
  void dispose() {
    _sosTimer?.cancel();
    _keyController.dispose();
    super.dispose();
  }

  String get _langLabel => settings.languageLabel;

  void _cycleLanguage() {
    settings.cycleLanguage();
    setState(() {});
    unawaited(
      voiceService.speak(settings.languageGreeting, settings.language),
    );
  }

  Future<void> _saveKey() async {
    final raw = _keyController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste your Gemini API key first')),
      );
      return;
    }
    await apiKeys.save(ApiKeyKind.gemini, raw);
    _keyController.clear();
    if (!mounted) return;
    setState(() => _keySaved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API key saved securely on this phone')),
    );
    unawaited(say('API key saved.'));
  }

  Future<void> _sos() async {
    if (_sosTimer != null) {
      _sosTimer?.cancel();
      _sosTimer = null;
      setState(() => _sosCount = 0);
      unawaited(say('SOS cancelled.'));
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('SOS emergency?'),
        content: const Text(
          'A 5 second countdown starts. Tap SOS again to cancel. '
          'After that, the emergency dialer opens with 112.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('No'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Start SOS'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _sosCount = 5);
    unawaited(say('SOS in 5 seconds. Tap SOS to cancel.'));
    _sosTimer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_sosCount <= 1) {
        t.cancel();
        _sosTimer = null;
        setState(() => _sosCount = 0);
        await agentHistory.add(
          AgentHistoryEntry(
            goal: 'SOS emergency',
            status: 'done',
            steps: 1,
            result: 'Emergency dialer opened with 112',
            at: DateTime.now(),
          ),
        );
        unawaited(say('Opening emergency dialer. Press call.'));
        await launchUrl(Uri.parse('tel:112'));
      } else {
        setState(() => _sosCount--);
      }
    });
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 176,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 44, color: ink),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: ink,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 22, 28, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(Icons.shield_outlined, size: 46, color: teal),
                          Icon(Icons.graphic_eq, size: 20, color: teal),
                        ],
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Kavach',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Language $_langLabel. Tap to change.',
                        child: Material(
                          color: pill,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            onTap: _cycleLanguage,
                            borderRadius: BorderRadius.circular(999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 10,
                              ),
                              child: Text(
                                _langLabel,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
                    decoration: BoxDecoration(
                      color: paleTeal,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFB9CACA)),
                    ),
                    child: Column(
                      children: [
                        Semantics(
                          button: true,
                          label: 'Voice Agent. Tap and speak your task.',
                          child: InkWell(
                            onTap: widget.onTalk,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 118,
                              height: 118,
                              decoration: const BoxDecoration(
                                color: teal,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.mic,
                                size: 56,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Voice Agent',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _keyController,
                                obscureText: true,
                                style: const TextStyle(fontSize: 18),
                                decoration: InputDecoration(
                                  hintText: _keySaved
                                      ? 'API Key saved'
                                      : 'API Key',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 18,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFC7D2D2),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFC7D2D2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            SizedBox(
                              height: 58,
                              child: FilledButton(
                                onPressed: _saveKey,
                                style: FilledButton.styleFrom(
                                  backgroundColor: teal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 30,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Save'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: _tile(
                          Icons.camera_alt_outlined,
                          'Scan Camera',
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ScanPage(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _tile(
                          Icons.medication_outlined,
                          'Medicine\nReminders',
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RemindersPage(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _tile(
                          Icons.groups_outlined,
                          'Family',
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const FamilyPage(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _tile(
                          Icons.elderly_outlined,
                          'For Old\nPeople',
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ElderPage(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Semantics(
                    button: true,
                    label: 'SOS emergency',
                    child: Material(
                      color: const Color(0xFFC62828),
                      borderRadius: BorderRadius.circular(20),
                      elevation: 3,
                      child: InkWell(
                        onTap: _sos,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'SOS',
                                    style: TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Icon(
                                    Icons.notifications_outlined,
                                    size: 30,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _sosTimer != null
                                    ? 'Calling in $_sosCount... tap to cancel'
                                    : 'Cancel Countdown',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
