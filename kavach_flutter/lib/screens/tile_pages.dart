import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';
import 'agent_page.dart';
import 'scan_page.dart';

const _cream = Color(0xFFF7F4EC);
const _ink = Color(0xFF1F2933);
const _teal = Color(0xFF0B6B6B);

Widget _header(BuildContext context, String title) {
  return Row(
    children: [
      IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_ios_new, size: 28, color: _ink),
        tooltip: 'Back to Home',
      ),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
      ),
    ],
  );
}

Widget _page(BuildContext context, String title, List<Widget> children) {
  return Scaffold(
    backgroundColor: _cream,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context, title),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Medicine Reminders tile page: add by type or voice, list, delete,
/// read aloud. Stored on device.
class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  final _controller = TextEditingController();
  List<String> _reminders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _reminders = p.getStringList('medicineReminders') ?? []);
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('medicineReminders', _reminders);
  }

  Future<void> _add(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() {
      _reminders = [..._reminders, t];
      _controller.clear();
    });
    await _save();
    unawaited(say('Reminder saved: $t'));
  }

  @override
  Widget build(BuildContext context) {
    return _page(context, 'Medicine Reminders', [
      const Text(
        'Type or speak, for example: Paracetamol at 9 in the morning.',
        style: TextStyle(fontSize: 17, color: Color(0xFF5B6B7F)),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _controller,
        style: const TextStyle(fontSize: 19, color: _ink),
        decoration: InputDecoration(
          hintText: 'Medicine and time',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onSubmitted: _add,
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 60,
              child: FilledButton.icon(
                onPressed: () => _add(_controller.text),
                style: FilledButton.styleFrom(backgroundColor: _teal),
                icon: const Icon(Icons.add_alarm_outlined),
                label: const Text(
                  'Add reminder',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          MicButton(size: 60, onTranscript: _add),
        ],
      ),
      const SizedBox(height: 20),
      if (_reminders.isEmpty)
        const Text(
          'No reminders yet. Add your first medicine above.',
          style: TextStyle(fontSize: 19, color: _ink),
        ),
      for (var i = 0; i < _reminders.length; i++)
        Card(
          color: Colors.white,
          child: ListTile(
            leading: const Icon(
              Icons.medication_outlined,
              color: _teal,
              size: 32,
            ),
            title: Text(_reminders[i], style: const TextStyle(fontSize: 20)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Delete reminder',
              onPressed: () async {
                final removed = _reminders[i];
                setState(() => _reminders = [..._reminders]..removeAt(i));
                await _save();
                unawaited(say('Deleted: $removed'));
              },
            ),
            onTap: () => say(_reminders[i]),
          ),
        ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => say(
          _reminders.isEmpty
              ? 'No medicine reminders.'
              : 'Your reminders: ${_reminders.join('. ')}',
        ),
        icon: const Icon(Icons.volume_up_outlined),
        label: const Text('Read all reminders'),
      ),
    ]);
  }
}

/// Family tile page: saved contacts, call, WhatsApp message, alert.
class FamilyPage extends StatefulWidget {
  const FamilyPage({super.key});
  @override
  State<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends State<FamilyPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  List<Map<String, String>> _contacts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('familyContacts') ?? '[]';
    if (mounted) {
      setState(
        () => _contacts = (jsonDecode(raw) as List)
            .map((e) => Map<String, String>.from(e as Map))
            .toList(),
      );
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('familyContacts', jsonEncode(_contacts));
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      unawaited(say('Write name and phone number first.'));
      return;
    }
    setState(() {
      _contacts = [
        ..._contacts,
        {'name': _name.text.trim(), 'phone': _phone.text.trim()},
      ];
      _name.clear();
      _phone.clear();
    });
    await _save();
    unawaited(say('Family contact saved.'));
  }

  @override
  Widget build(BuildContext context) {
    return _page(context, 'Family', [
      const Text(
        'Save family contacts. Call, WhatsApp, or send an alert.',
        style: TextStyle(fontSize: 17, color: Color(0xFF5B6B7F)),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _name,
        style: const TextStyle(fontSize: 19, color: _ink),
        decoration: InputDecoration(
          hintText: 'Name, for example Amma',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        style: const TextStyle(fontSize: 19, color: _ink),
        decoration: InputDecoration(
          hintText: 'Phone number with country code',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 60,
        child: FilledButton.icon(
          onPressed: _add,
          style: FilledButton.styleFrom(backgroundColor: _teal),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text(
            'Save contact',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      const SizedBox(height: 20),
      if (_contacts.isEmpty)
        const Text(
          'No family contacts yet. Add Amma or family above.',
          style: TextStyle(fontSize: 19, color: _ink),
        ),
      for (var i = 0; i < _contacts.length; i++)
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _contacts[i]['name']!,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                Text(
                  _contacts[i]['phone']!,
                  style: const TextStyle(fontSize: 17, color: _ink),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          launchUrl(Uri.parse('tel:${_contacts[i]['phone']}')),
                      icon: const Icon(Icons.call_outlined),
                      label: const Text('Call'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(
                          'https://wa.me/${_contacts[i]['phone']!.replaceAll(RegExp(r'[^0-9]'), '')}'
                          '?text=${Uri.encodeComponent('Hello, this is Kavach. I need your help.')}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp alert'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      tooltip: 'Delete contact',
                      onPressed: () async {
                        setState(
                          () => _contacts = [..._contacts]..removeAt(i),
                        );
                        await _save();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ]);
  }
}

/// For Old People (Elder) tile page: very big buttons, voice in
/// Hindi / Telugu / English, medicine, call family, scam warning,
/// SOS and simple tasks. No small text, no confusion.
class ElderPage extends StatefulWidget {
  const ElderPage({super.key});
  @override
  State<ElderPage> createState() => _ElderPageState();
}

class _ElderPageState extends State<ElderPage> {
  final _scamController = TextEditingController();
  String _scamResult = '';

  @override
  void dispose() {
    _scamController.dispose();
    super.dispose();
  }

  void _open(Widget page) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => page));

  void _checkScam() {
    final text = _scamController.text.toLowerCase();
    final danger = [
      'otp',
      'pin',
      'password',
      'cvv',
      'kyc',
      'lottery',
      'prize',
      'account will be closed',
      'account band',
      'urgent',
      'gift card',
      'send money',
      'paise bhejo',
      'click this link',
      'verify now',
    ];
    final hits = danger.where(text.contains).length;
    final verdict = text.trim().isEmpty
        ? 'Paste the message first, then tap Check.'
        : hits >= 2
        ? 'FRAUD. Do not reply. Do not send OTP, PIN or money. '
              'Call family first.'
        : hits == 1
        ? 'RISKY. Be careful. Do not share OTP or PIN. '
              'Ask family before doing anything.'
        : 'Looks SAFE. Still, never share OTP or PIN with anyone.';
    setState(() => _scamResult = verdict);
    unawaited(say(verdict));
  }

  Widget _bigButton(
    IconData icon,
    String label,
    String sub,
    Color color,
    VoidCallback onTap,
  ) {
    return SizedBox(
      height: 104,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 44),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(sub, style: const TextStyle(fontSize: 17)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _page(context, 'For Old People', [
      const Text(
        'Big buttons. Tap and speak. Voice in your language.',
        style: TextStyle(fontSize: 19, color: Color(0xFF5B6B7F)),
      ),
      const SizedBox(height: 16),
      SegmentedButton<String>(
        style: SegmentedButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          minimumSize: const Size(0, 60),
        ),
        segments: const [
          ButtonSegment(value: 'en-IN', label: Text('English')),
          ButtonSegment(value: 'hi-IN', label: Text('Hindi')),
          ButtonSegment(value: 'te-IN', label: Text('Telugu')),
        ],
        selected: {settings.language},
        onSelectionChanged: (sel) {
          settings.setLanguage(sel.first);
          setState(() {});
          unawaited(
            voiceService.speak(settings.languageGreeting, settings.language),
          );
        },
      ),
      const SizedBox(height: 20),
      _bigButton(
        Icons.mic_outlined,
        'Talk',
        'Speak, Kavach will do the task',
        _teal,
        () => _open(const AgentPage(autoListen: true)),
      ),
      const SizedBox(height: 14),
      _bigButton(
        Icons.medication_outlined,
        'Medicine',
        'Reminders, read medicine aloud',
        _ink,
        () => _open(const RemindersPage()),
      ),
      const SizedBox(height: 14),
      _bigButton(
        Icons.call_outlined,
        'Call Family',
        'Call or WhatsApp family',
        _teal,
        () => _open(const FamilyPage()),
      ),
      const SizedBox(height: 14),
      _bigButton(
        Icons.camera_alt_outlined,
        'Scan and Read',
        'Medicine, bill, notice, currency',
        _ink,
        () => _open(const ScanPage()),
      ),
      const SizedBox(height: 14),
      _bigButton(
        Icons.smart_toy_outlined,
        'Simple Tasks',
        'WhatsApp, Maps, search, settings',
        _teal,
        () => _open(const AgentPage()),
      ),
      const SizedBox(height: 24),
      const Text(
        'Scam Warning',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Paste a suspicious message. Kavach will warn you.',
        style: TextStyle(fontSize: 18, color: Color(0xFF5B6B7F)),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _scamController,
        maxLines: 3,
        style: const TextStyle(fontSize: 19, color: _ink),
        decoration: InputDecoration(
          hintText: 'Paste message here',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 68,
        child: FilledButton.icon(
          onPressed: _checkScam,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB3261E),
            textStyle: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          icon: const Icon(Icons.shield_outlined, size: 30),
          label: const Text('Check this message'),
        ),
      ),
      if (_scamResult.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            _scamResult,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
        ),
      const SizedBox(height: 24),
      _bigButton(
        Icons.sos_outlined,
        'SOS Help',
        'Emergency call 112',
        const Color(0xFFC62828),
        () async {
          await say('Opening emergency dialer 112. Press call.');
          await launchUrl(Uri.parse('tel:112'));
        },
      ),
    ]);
  }
}
