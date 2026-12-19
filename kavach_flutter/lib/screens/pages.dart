import 'package:flutter/foundation.dart';
// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kavach_client/kavach_client.dart';

import '../client.dart';
import '../services/barcode_service.dart';
import '../services/command_parser.dart';
import '../services/location_service.dart';
import '../services/readers.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

Widget _grid(List<Widget> children) {
  return GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 1.05,
    children: children,
  );
}

/// Scan page with modes: Medicine/Notice, UPI QR Payment, Currency
/// Note, Signboard/Bus. Typed/demo fallbacks so demo never fails.
/// Kavach only reads and warns — it never initiates payment.
class ScanPage extends StatefulWidget {
  final String initialMode;
  const ScanPage({super.key, this.initialMode = 'notice'});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _controller = TextEditingController();
  late String _mode = widget.initialMode;
  bool _busy = false;
  String _resultText = '';

  Future<void> _showCustomResult(
    String verdict,
    String spoken,
    String easyLines,
    String saveText,
  ) async {
    // Save to history/alerts through the existing server path.
    try {
      final location = await locationService.currentLocationText();
      await client.raksha.checkText(
        saveText,
        settings.mode,
        settings.language,
        'camera',
        location,
      );
    } catch (_) {
      // Offline: still show + speak the local result.
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          result: RakshaResult(
            verdict: verdict,
            spokenText: spoken,
            easyLines: easyLines,
            reasons: '',
            confidence: 90,
            detectedLanguage: settings.language,
          ),
          mode: settings.mode,
          language: settings.language,
        ),
      ),
    );
  }

  Future<void> _handleQr(String raw) async {
    final info = parseUpiQr(raw);
    final spoken = info.spoken(settings.language);
    final verdict = !info.isUpi
        ? 'RISKY'
        : info.amountMissing
        ? 'RISKY'
        : 'SAFE';
    setState(() => _resultText = info.easyLines);
    await _showCustomResult(
      verdict,
      spoken,
      info.easyLines,
      info.amountMissing
          ? 'QR code scan, receive money scan, amount missing. '
                'Receiver ${info.receiverName} ${info.receiverVpa}'
          : 'UPI QR payment ${info.amount} rupees to '
                '${info.receiverName} ${info.receiverVpa}',
    );
  }

  Future<void> _scanQr(ImageSource source) async {
    if (kIsWeb && source == ImageSource.camera) {
      await say('QR scan phone par chalega. Yahan UPI text paste karo.');
      return;
    }
    setState(() => _busy = true);
    try {
      final img = await ImagePicker().pickImage(source: source);
      if (img == null) return;
      final raw = await scanBarcodeFromImage(img.path);
      if (raw.isEmpty) {
        await say(
          kIsWeb
              ? 'Web par QR scan nahi hota. UPI text paste karo.'
              : 'QR nahi mila. Paas se phir photo lo.',
        );
        return;
      }
      _controller.text = raw;
      await _handleQr(raw);
    } catch (_) {
      await say('QR scan fail hua. UPI text paste karke try karo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scanCurrency(ImageSource source) async {
    setState(() => _busy = true);
    final text = await pickAndOcr(context, source);
    if (mounted) setState(() => _busy = false);
    if (text.isEmpty || !mounted) return;
    final denomination = detectDenomination(text);
    final spoken = denominationSpoken(denomination, settings.language);
    setState(() => _resultText = spoken);
    await _showCustomResult(
      denomination == null ? 'RISKY' : 'SAFE',
      spoken,
      denomination == null
          ? 'Note pakka nahi pata.\nPaas lao, phir scan karo.'
          : 'Rs $denomination note',
      'Currency note scan: ${denomination ?? 'unknown'} rupees. $text',
    );
  }

  Future<void> _scanSignboard(ImageSource source) async {
    setState(() => _busy = true);
    final text = await pickAndOcr(context, source);
    if (mounted) setState(() => _busy = false);
    if (text.isEmpty || !mounted) return;
    final summary = signboardSummary(text);
    setState(() => _resultText = summary);
    await _showCustomResult(
      'SAFE',
      summary.replaceAll('\n', '. '),
      summary,
      'Signboard: $summary',
    );
  }

  Future<void> _scanNotice(ImageSource source) async {
    setState(() => _busy = true);
    final text = await pickAndOcr(context, source);
    if (mounted) setState(() => _busy = false);
    if (text.isEmpty || !mounted) return;
    _controller.text = text;
    await runCheck(context, text, 'camera');
  }

  Future<void> _cameraAction() => switch (_mode) {
    'qr' => _scanQr(ImageSource.camera),
    'currency' => _scanCurrency(ImageSource.camera),
    'signboard' => _scanSignboard(ImageSource.camera),
    _ => _scanNotice(ImageSource.camera),
  };

  Future<void> _galleryAction() => switch (_mode) {
    'qr' => _scanQr(ImageSource.gallery),
    'currency' => _scanCurrency(ImageSource.gallery),
    'signboard' => _scanSignboard(ImageSource.gallery),
    _ => _scanNotice(ImageSource.gallery),
  };

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Scan',
      helpText:
          'Upar mode chuno: notice, UPI QR, currency note, ya signboard. '
          'Camera button dabao, main padh kar suna dunga. '
          'Payment main kabhi nahi karta, sirf amount batata hoon.',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KavachImage(asset: 'assets/images/kavach_hero.webp'),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in [
                  ('notice', Icons.description, 'Notice'),
                  ('qr', Icons.qr_code_scanner, 'UPI QR'),
                  ('currency', Icons.currency_rupee, 'Note'),
                  ('signboard', Icons.signpost, 'Board'),
                ])
                  ChoiceChip(
                    avatar: Icon(m.$2, size: 20),
                    label: Text(m.$3, style: const TextStyle(fontSize: 18)),
                    selected: _mode == m.$1,
                    onSelected: (_) {
                      setState(() => _mode = m.$1);
                      say('${m.$3} mode on hai.');
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _grid([
              BigButton(
                icon: Icons.camera_alt,
                label: 'Camera Scan',
                sub: switch (_mode) {
                  'qr' => 'payment QR photo',
                  'currency' => 'note ki photo',
                  'signboard' => 'board ki photo',
                  _ => 'medicine / notice',
                },
                onTap: _busy ? null : _cameraAction,
              ),
              BigButton(
                icon: Icons.photo_library,
                label: 'Gallery Photo',
                sub: 'saved photo padho',
                onTap: _busy ? null : _galleryAction,
              ),
            ]),
            if (_mode == 'currency') ...[
              const SizedBox(height: 18),
              const Text(
                'Demo note chuno (scan na ho to):',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in [10, 20, 50, 100, 200, 500])
                    ActionChip(
                      avatar: const Icon(Icons.currency_rupee, size: 18),
                      label: Text('$d', style: const TextStyle(fontSize: 19)),
                      onPressed: () async {
                        final spoken = denominationSpoken(
                          d,
                          settings.language,
                        );
                        setState(() => _resultText = spoken);
                        await _showCustomResult(
                          'SAFE',
                          spoken,
                          'Rs $d note',
                          'Currency note demo: $d rupees',
                        );
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text(
              _mode == 'qr'
                  ? 'Ya UPI QR text paste karo:'
                  : 'Ya text type / paste karo:',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              maxLines: 3,
              style: TextStyle(fontSize: 19 * settings.fontScale),
              decoration: InputDecoration(
                hintText: _mode == 'qr'
                    ? 'upi://pay?pa=shop@upi&pn=Shop&am=250'
                    : 'OTP bhejo warna account band ho jayega',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            BigButton(
              icon: Icons.shield,
              label: _mode == 'qr' ? 'QR Amount Suno' : 'Check Karo',
              sub: _mode == 'qr'
                  ? 'payment nahi hoga, sirf sunega'
                  : 'safe hai ya fraud',
              onTap: _busy
                  ? null
                  : () async {
                      if (_mode == 'qr') {
                        await _handleQr(_controller.text);
                      } else if (_mode == 'currency') {
                        final d = detectDenomination(_controller.text);
                        final spoken = denominationSpoken(
                          d,
                          settings.language,
                        );
                        await _showCustomResult(
                          d == null ? 'RISKY' : 'SAFE',
                          spoken,
                          d == null ? 'Note pakka nahi pata.' : 'Rs $d note',
                          'Currency note text: ${_controller.text}',
                        );
                      } else if (_mode == 'signboard') {
                        final summary = signboardSummary(_controller.text);
                        await _showCustomResult(
                          'SAFE',
                          summary.replaceAll('\n', '. '),
                          summary,
                          'Signboard: $summary',
                        );
                      } else {
                        await runCheck(context, _controller.text, 'text');
                      }
                    },
            ),
            if (_resultText.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                _resultText,
                style: TextStyle(
                  fontSize: 22 * settings.fontScale,
                  height: settings.lineSpacing,
                  letterSpacing: 0.8,
                ),
              ),
            ],
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

/// Voice page: speak or type a command, app does it. Full app control.
class VoicePage extends StatefulWidget {
  final void Function(String commandText) onCommand;
  const VoicePage({super.key, required this.onCommand});
  @override
  State<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends State<VoicePage> {
  final _controller = TextEditingController();
  String _last = '';

  void _run(String text) {
    final parsed = parseCommand(text);
    setState(() => _last = 'Suna: "$text"\nAction: ${parsed.label}');
    widget.onCommand(text);
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Voice Control',
      helpText:
          'Mic dabao aur bolo: scan medicine, family kholo, SOS madad karo. '
          'Main poora app awaaz se chala dunga.',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: MicButton(onTranscript: _run)),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'hi-IN', label: Text('Hindi')),
                ButtonSegment(value: 'te-IN', label: Text('Telugu')),
                ButtonSegment(value: 'en-IN', label: Text('English')),
              ],
              selected: {settings.language},
              onSelectionChanged: (s) =>
                  settings.update(() => settings.language = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              style: const TextStyle(fontSize: 20),
              decoration: const InputDecoration(
                hintText: 'Command type karo: family kholo',
                border: OutlineInputBorder(),
              ),
              onSubmitted: _run,
            ),
            const SizedBox(height: 10),
            BigButton(
              icon: Icons.play_arrow,
              label: 'Command Chalao',
              onTap: () => _run(_controller.text),
            ),
            if (_last.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(_last, style: const TextStyle(fontSize: 18)),
            ],
            const SizedBox(height: 18),
            const Text(
              'Bol kar dekho:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ex in commandExamples)
                  ActionChip(
                    avatar: const Icon(Icons.mic, size: 18),
                    label: Text(ex, style: const TextStyle(fontSize: 16)),
                    onPressed: () => _run(ex),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Easy Read page for dyslexia: short lines, big spaced text, read aloud.
class EasyReadPage extends StatefulWidget {
  const EasyReadPage({super.key});
  @override
  State<EasyReadPage> createState() => _EasyReadPageState();
}

class _EasyReadPageState extends State<EasyReadPage> {
  final _controller = TextEditingController();
  String _lines = '';

  void _simplify() {
    final clean = _controller.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) {
      say('Pehle text likho ya scan karo.');
      return;
    }
    final parts = clean
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .map((s) {
          final words = s.trim().split(' ');
          // Chunk long sentences into short lines for dyslexia reading.
          final chunks = <String>[];
          for (var i = 0; i < words.length; i += 7) {
            chunks.add(words.skip(i).take(7).join(' '));
          }
          return chunks.join('\n');
        })
        .join('\n\n');
    setState(() => _lines = parts);
    say(parts.replaceAll('\n', '. '));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => PageScaffold(
        creamBackground: true,
        title: 'Easy Read',
        helpText:
            'Text paste karo ya scan karo. Main chhoti easy lines bana kar '
            'padh kar suna dunga. Bada text aur dheere awaaz ke button bhi hain.',
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                maxLines: 4,
                style: TextStyle(
                  fontSize: 20 * settings.fontScale,
                  height: settings.lineSpacing,
                  letterSpacing: 1.0,
                ),
                decoration: const InputDecoration(
                  hintText: 'Notice / message yahan paste karo',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              _grid([
                BigButton(
                  icon: Icons.menu_book,
                  label: 'Easy Banao',
                  sub: 'padh kar sunao',
                  onTap: _simplify,
                ),
                BigButton(
                  icon: Icons.camera_alt,
                  label: 'Scan Karo',
                  sub: 'photo se padho',
                  onTap: () async {
                    final text = await pickAndOcr(
                      context,
                      ImageSource.camera,
                    );
                    if (text.isEmpty) return;
                    _controller.text = text;
                    _simplify();
                  },
                ),
                BigButton(
                  icon: Icons.text_increase,
                  label: 'Bada Text',
                  onTap: () => settings.update(
                    () => settings.fontScale = (settings.fontScale + 0.15)
                        .clamp(0.8, 1.8),
                  ),
                ),
                BigButton(
                  icon: Icons.text_decrease,
                  label: 'Chhota Text',
                  onTap: () => settings.update(
                    () => settings.fontScale = (settings.fontScale - 0.15)
                        .clamp(0.8, 1.8),
                  ),
                ),
                BigButton(
                  icon: Icons.contrast,
                  label: settings.highContrast ? 'Cream Mode' : 'Dark Mode',
                  sub: 'contrast badlo',
                  onTap: () => settings.update(
                    () => settings.highContrast = !settings.highContrast,
                  ),
                ),
                BigButton(
                  icon: Icons.slow_motion_video,
                  label: 'Dheere Sunao',
                  onTap: () {
                    settings.update(
                      () => settings.voiceSpeed = (settings.voiceSpeed - 0.08)
                          .clamp(0.25, 0.8),
                    );
                    if (_lines.isNotEmpty) {
                      say(_lines.replaceAll('\n', '. '));
                    }
                  },
                ),
              ]),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.format_line_spacing),
                  Expanded(
                    child: Slider(
                      value: settings.lineSpacing,
                      min: 1.2,
                      max: 2.4,
                      divisions: 6,
                      label: 'Line gap',
                      onChanged: (v) =>
                          settings.update(() => settings.lineSpacing = v),
                    ),
                  ),
                  const Text('Line gap', style: TextStyle(fontSize: 16)),
                ],
              ),
              if (_lines.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: settings.highContrast
                        ? Colors.black
                        : const Color(0xFFFFF8E7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KavachColors.mint, width: 2),
                  ),
                  child: Text(
                    _lines,
                    style: TextStyle(
                      fontSize: 26 * settings.fontScale,
                      height: settings.lineSpacing,
                      letterSpacing: 1.2,
                      color: settings.highContrast ? Colors.yellow : null,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                BigButton(
                  icon: Icons.replay,
                  label: 'Phir Se Sunao',
                  onTap: () => say(_lines.replaceAll('\n', '. ')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Medicine page: scan strip, expiry, reminders saved on server.
class MedicinePage extends StatefulWidget {
  const MedicinePage({super.key});
  @override
  State<MedicinePage> createState() => _MedicinePageState();
}

class _MedicinePageState extends State<MedicinePage> {
  final _name = TextEditingController();
  final _time = TextEditingController();
  late Future<List<Reminder>> _future;

  @override
  void initState() {
    super.initState();
    _future = client.raksha.listReminders();
  }

  void _refresh() => setState(() => _future = client.raksha.listReminders());

  Future<void> _add() async {
    try {
      await client.raksha.addReminder(
        _name.text,
        _time.text,
        settings.language,
      );
      await say('Reminder save ho gaya. ${_name.text}, ${_time.text}.');
      _name.clear();
      _time.clear();
      _refresh();
    } catch (_) {
      await say('Reminder save nahi hua. Server check karo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Medicine',
      helpText:
          'Dawai scan karo, expiry suno. Neeche dawai ka naam aur time '
          'likh kar reminder save karo.',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BigButton(
              icon: Icons.medication,
              label: 'Dawai Scan Karo',
              sub: 'expiry suno',
              onTap: () async {
                final text = await pickAndOcr(context, ImageSource.camera);
                if (text.isEmpty) return;
                _name.text = text.split('\n').first.trim();
                if (!context.mounted) return;
                await runCheck(context, text, 'camera');
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Reminder banao:',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              style: const TextStyle(fontSize: 20),
              decoration: const InputDecoration(
                labelText: 'Dawai ka naam',
                hintText: 'Paracetamol',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _time,
              style: const TextStyle(fontSize: 20),
              decoration: const InputDecoration(
                labelText: 'Time',
                hintText: 'subah 8 baje',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            BigButton(
              icon: Icons.alarm_add,
              label: 'Reminder Save Karo',
              onTap: _add,
            ),
            const SizedBox(height: 20),
            const Text(
              'Mere reminders:',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            FutureBuilder<List<Reminder>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return const Text(
                    'Server se connect nahi hua.',
                    style: TextStyle(fontSize: 18),
                  );
                }
                final rows = snap.data ?? [];
                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Abhi koi reminder nahi.',
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final r in rows)
                      ListTile(
                        leading: const Icon(Icons.medication, size: 34),
                        title: Text(
                          r.name,
                          style: const TextStyle(fontSize: 20),
                        ),
                        subtitle: Text(
                          r.timeText,
                          style: const TextStyle(fontSize: 17),
                        ),
                        trailing: IconButton(
                          tooltip: 'Reminder delete karo',
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            if (r.id != null) {
                              await client.raksha.deleteReminder(r.id!);
                            }
                            _refresh();
                          },
                        ),
                        onTap: () => say('${r.name}, ${r.timeText}'),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// SOS page: huge button, location explanation, shake note.
class SosPage extends StatelessWidget {
  const SosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'SOS',
      helpText:
          'Laal SOS button dabao. Family ko alert jayega. '
          'Phone zor se hilane se bhi SOS confirm hoga.',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: 'SOS, madad ke liye dabao',
              child: InkWell(
                onTap: () => sendSos(context),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 230,
                  height: 230,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: KavachColors.danger,
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sos, size: 90, color: Colors.white),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            BigButton(
              icon: Icons.call,
              label: 'Family Ko Call Karo',
              color: KavachColors.safe,
              onTap: callFamily,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on, size: 30),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Location sirf SOS / fraud alert par',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Permission doge to SOS aur fraud alert ke saath '
                      'tumhari location family ko jayegi, taaki woh tumhe '
                      'dhoondh sake. Koi continuous tracking nahi hai. '
                      'Permission na do to bhi SOS chalega.',
                      style: TextStyle(fontSize: 17, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    BigButton(
                      icon: Icons.my_location,
                      label: 'Location Permission Do',
                      onTap: () async {
                        final ok = await locationService.requestPermission();
                        await say(
                          ok
                              ? 'Location on hai. Sirf SOS par jayegi.'
                              : 'Location nahi mili. SOS phir bhi chalega.',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.vibration, size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Phone zor se hilao = SOS confirm screen khulegi. '
                    'Galti se hile to Cancel dabao.',
                    style: TextStyle(fontSize: 17, height: 1.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings page: language, voice speed, font, contrast, toggles.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final _phone = TextEditingController(text: settings.familyPhone);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => PageScaffold(
        title: 'Settings',
        helpText:
            'Yahan bhasha, awaaz ki speed, bada text, dark mode, '
            'shake SOS aur family number set karo.',
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KavachImage(
                asset: 'assets/images/kavach_logo.webp',
                height: 130,
              ),
              const SizedBox(height: 16),
              const Text(
                'Bhasha / Language',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'hi-IN', label: Text('Hindi')),
                  ButtonSegment(value: 'te-IN', label: Text('Telugu')),
                  ButtonSegment(value: 'en-IN', label: Text('English')),
                ],
                selected: {settings.language},
                onSelectionChanged: (s) =>
                    settings.update(() => settings.language = s.first),
              ),
              const SizedBox(height: 20),
              Text(
                'Awaaz speed: ${settings.voiceSpeed.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 19),
              ),
              Slider(
                value: settings.voiceSpeed,
                min: 0.25,
                max: 0.8,
                divisions: 11,
                onChanged: (v) =>
                    settings.update(() => settings.voiceSpeed = v),
                onChangeEnd: (_) => say('Awaaz speed aisi rahegi.'),
              ),
              Text(
                'Text size: ${(settings.fontScale * 100).round()}%',
                style: const TextStyle(fontSize: 19),
              ),
              Slider(
                value: settings.fontScale,
                min: 0.8,
                max: 1.8,
                divisions: 10,
                onChanged: (v) => settings.update(() => settings.fontScale = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.contrast, size: 30),
                title: const Text(
                  'High contrast / dark mode',
                  style: TextStyle(fontSize: 19),
                ),
                value: settings.highContrast,
                onChanged: (v) =>
                    settings.update(() => settings.highContrast = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.vibration, size: 30),
                title: const Text(
                  'Vibration (haptics)',
                  style: TextStyle(fontSize: 19),
                ),
                value: settings.haptics,
                onChanged: (v) => settings.update(() => settings.haptics = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.phone_android, size: 30),
                title: const Text(
                  'Shake phone = SOS confirm',
                  style: TextStyle(fontSize: 19),
                ),
                subtitle: const Text(
                  'Confirm screen aayegi, cancel kar sakte ho',
                ),
                value: settings.shakeSos,
                onChanged: (v) => settings.update(() => settings.shakeSos = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.location_on, size: 30),
                title: const Text(
                  'SOS par location bhejo',
                  style: TextStyle(fontSize: 19),
                ),
                subtitle: const Text('Sirf SOS/fraud alert par, tracking nahi'),
                value: settings.shareLocation,
                onChanged: (v) =>
                    settings.update(() => settings.shareLocation = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                style: const TextStyle(fontSize: 20),
                decoration: const InputDecoration(
                  labelText: 'Family phone number',
                  hintText: '9876543210',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              BigButton(
                icon: Icons.save,
                label: 'Number Save Karo',
                onTap: () async {
                  settings.update(
                    () => settings.familyPhone = _phone.text.trim(),
                  );
                  await say('Family number save ho gaya.');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
