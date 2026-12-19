import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../services/command_parser.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';
import 'list_screens.dart';
import 'pages.dart';

/// App shell: bottom navigation (Home, Scan, Voice, SOS, Family) plus
/// shake-to-SOS motion sensor and the voice-command executor that can
/// control every feature of the app.
class KavachShell extends StatefulWidget {
  const KavachShell({super.key});
  @override
  State<KavachShell> createState() => _KavachShellState();
}

class _KavachShellState extends State<KavachShell> {
  int _tab = 0;
  StreamSubscription<AccelerometerEvent>? _shakeSub;
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);
  bool _confirmingSos = false;

  @override
  void initState() {
    super.initState();
    _startShakeListener();
    settings.addListener(_startShakeListener);
  }

  @override
  void dispose() {
    settings.removeListener(_startShakeListener);
    _shakeSub?.cancel();
    super.dispose();
  }

  /// Motion sensor: hard shake -> SOS confirmation countdown with
  /// Cancel, so a false alarm never sends. No-op on web.
  void _startShakeListener() {
    _shakeSub?.cancel();
    if (kIsWeb || !settings.shakeSos) return;
    try {
      _shakeSub = accelerometerEventStream().listen((e) {
        final magnitude = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        final now = DateTime.now();
        if (magnitude > 28 &&
            now.difference(_lastShake) > const Duration(seconds: 4) &&
            !_confirmingSos) {
          _lastShake = now;
          _confirmShakeSos();
        }
      }, onError: (_) {});
    } catch (_) {
      // No accelerometer: shake SOS simply stays off.
    }
  }

  Future<void> _confirmShakeSos() async {
    _confirmingSos = true;
    await haptic(true);
    await say('Shake mila. SOS bhejun? Cancel karne ke liye button dabao.');
    if (!mounted) {
      _confirmingSos = false;
      return;
    }
    var seconds = 5;
    Timer? timer;
    final send = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              seconds--;
              if (seconds <= 0) {
                t.cancel();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              } else {
                setDialogState(() {});
              }
            });
            return AlertDialog(
              icon: const Icon(Icons.sos, size: 64, color: Colors.red),
              title: Text(
                'SOS bhejun? $seconds',
                style: const TextStyle(fontSize: 28),
              ),
              content: const Text(
                'Phone hila hai. Kuch na karo to SOS family ko jayega.',
                style: TextStyle(fontSize: 19),
              ),
              actions: [
                FilledButton.icon(
                  onPressed: () {
                    timer?.cancel();
                    Navigator.pop(dialogContext, false);
                  },
                  icon: const Icon(Icons.cancel),
                  label: const Text(
                    'Cancel, galti se hila',
                    style: TextStyle(fontSize: 19),
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                  ),
                  onPressed: () {
                    timer?.cancel();
                    Navigator.pop(dialogContext, true);
                  },
                  icon: const Icon(Icons.sos),
                  label: const Text(
                    'Haan, SOS bhejo',
                    style: TextStyle(fontSize: 19),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    timer?.cancel();
    _confirmingSos = false;
    if (send == true && mounted) {
      await sendSos(context);
    } else {
      await say('SOS cancel ho gaya. Sab theek hai.');
    }
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  /// Voice control: every feature reachable by speaking/typing.
  Future<void> executeCommand(String text) async {
    final parsed = parseCommand(text);
    switch (parsed.command) {
      case KavachCommand.sos:
        await sendSos(context);
      case KavachCommand.callFamily:
        await say('Family ko call kar raha hoon.');
        await callFamily();
      case KavachCommand.scanMedicine:
        _push(const MedicinePage());
        await say('Medicine page khul gaya. Dawai scan karo.');
      case KavachCommand.scanQr:
        _push(const ScanPage(initialMode: 'qr'));
        await say('QR scan page khul gaya. Payment QR ki photo lo.');
      case KavachCommand.readCurrency:
        _push(const ScanPage(initialMode: 'currency'));
        await say('Currency page khul gaya. Note ki photo lo.');
      case KavachCommand.readSignboard:
        _push(const ScanPage(initialMode: 'signboard'));
        await say('Signboard page khul gaya. Board ki photo lo.');
      case KavachCommand.checkScam:
        setState(() => _tab = 1);
        await say('Scan page khul gaya. Message scan ya type karo.');
      case KavachCommand.repeat:
        await voiceService.repeatLast();
      case KavachCommand.slower:
        settings.update(
          () => settings.voiceSpeed = (settings.voiceSpeed - 0.08).clamp(
            0.25,
            0.8,
          ),
        );
        await say('Awaaz dheere kar di.');
      case KavachCommand.faster:
        settings.update(
          () => settings.voiceSpeed = (settings.voiceSpeed + 0.08).clamp(
            0.25,
            0.8,
          ),
        );
        await say('Awaaz tez kar di.');
      case KavachCommand.biggerText:
        settings.update(
          () => settings.fontScale = (settings.fontScale + 0.2).clamp(0.8, 1.8),
        );
        await say('Text bada kar diya.');
      case KavachCommand.smallerText:
        settings.update(
          () => settings.fontScale = (settings.fontScale - 0.2).clamp(0.8, 1.8),
        );
        await say('Text chhota kar diya.');
      case KavachCommand.langHindi:
        settings.update(() => settings.language = 'hi-IN');
        await say('Hindi bhasha on hai.');
      case KavachCommand.langTelugu:
        settings.update(() => settings.language = 'te-IN');
        await say('Telugu bhasha on hai.');
      case KavachCommand.langEnglish:
        settings.update(() => settings.language = 'en-IN');
        await say('English language is on.');
      case KavachCommand.openScan:
        setState(() => _tab = 1);
        await say('Scan page khul gaya.');
      case KavachCommand.openVoice:
        setState(() => _tab = 2);
        await say('Voice page khul gaya. Bolo kya karna hai.');
      case KavachCommand.openEasyRead:
        _push(const EasyReadPage());
        await say('Easy Read page khul gaya.');
      case KavachCommand.openMedicine:
        _push(const MedicinePage());
        await say('Medicine page khul gaya.');
      case KavachCommand.openFamily:
        setState(() => _tab = 4);
        await say('Family alerts khul gaye.');
      case KavachCommand.openHistory:
        _push(const HistoryScreen());
        await say('History khul gayi.');
      case KavachCommand.openSettings:
        _push(const SettingsPage());
        await say('Settings khul gayi.');
      case KavachCommand.openHome:
        Navigator.popUntil(context, (r) => r.isFirst);
        setState(() => _tab = 0);
        await say('Home page par aa gaye.');
      case KavachCommand.goBack:
        if (Navigator.canPop(context)) Navigator.pop(context);
      case KavachCommand.unknown:
        // Not a command: treat spoken text as a message to check.
        await runCheck(context, text, 'voice');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        onCommand: executeCommand,
        goTab: (i) => setState(() => _tab = i),
        push: _push,
      ),
      const ScanPage(),
      VoicePage(onCommand: executeCommand),
      const SosPage(),
      const FamilyAlertsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          haptic();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.camera_alt),
            label: 'Scan',
          ),
          NavigationDestination(icon: Icon(Icons.mic), label: 'Voice'),
          NavigationDestination(icon: Icon(Icons.sos), label: 'SOS'),
          NavigationDestination(
            icon: Icon(Icons.family_restroom),
            label: 'Family',
          ),
        ],
      ),
    );
  }
}

/// Home: hero image, 3 mode cards, giant mic, quick actions grid.
class HomePage extends StatelessWidget {
  final void Function(String) onCommand;
  final void Function(int) goTab;
  final void Function(Widget) push;
  const HomePage({
    super.key,
    required this.onCommand,
    required this.goTab,
    required this.push,
  });

  Widget _modeCard(
    BuildContext context,
    String mode,
    IconData icon,
    String title,
    String sub,
  ) {
    final selected = settings.mode == mode;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$title mode. $sub',
        child: InkWell(
          onTap: () {
            settings.update(() => settings.mode = mode);
            haptic();
            say('$title mode on hai.');
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
            decoration: BoxDecoration(
              gradient: selected ? KavachColors.primaryGradient : null,
              color: selected ? null : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: selected ? Colors.transparent : KavachColors.mint,
              ),
              boxShadow: KavachColors.softShadow(
                selected ? KavachColors.teal : KavachColors.navy,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 38,
                  color: selected ? Colors.white : KavachColors.teal,
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : KavachColors.ink,
                  ),
                ),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: selected ? Colors.white70 : KavachColors.muted,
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
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => PageScaffold(
        title: 'Kavach',
        helpText:
            'Kavach mein swagat hai. Bada mic dabao aur bolo. '
            'Ya neeche ke bade button dabao: Scan, Medicine, SOS, Family.',
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  const KavachImage(
                    asset: 'assets/images/kavach_hero.webp',
                    height: 215,
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: KavachColors.heroGradient,
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.shield, color: Colors.white, size: 30),
                            SizedBox(width: 8),
                            Text(
                              'KAVACH',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Point camera. Ask by voice. Hear the answer. '
                          'No reading needed.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17 * settings.fontScale,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _modeCard(
                    context,
                    'blind',
                    Icons.visibility_off,
                    'Blind',
                    'voice only',
                  ),
                  const SizedBox(width: 10),
                  _modeCard(
                    context,
                    'easy',
                    Icons.menu_book,
                    'Easy Read',
                    'dyslexia',
                  ),
                  const SizedBox(width: 10),
                  _modeCard(
                    context,
                    'elder',
                    Icons.elderly,
                    'Elder',
                    'Hindi/Telugu',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: MicButton(
                  size: 180,
                  onTranscript: onCommand,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Bolo: "dawai scan karo", "family kholo", "SOS madad karo"',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.98,
                children: [
                  BigButton(
                    icon: Icons.camera_alt,
                    label: 'Scan',
                    color: KavachColors.navy2,
                    sub: 'medicine / notice',
                    onTap: () => goTab(1),
                  ),
                  BigButton(
                    icon: Icons.mic,
                    label: 'Voice Control',
                    color: KavachColors.teal,
                    sub: 'bolo, app chalega',
                    onTap: () => goTab(2),
                  ),
                  BigButton(
                    icon: Icons.shield,
                    label: 'Scam Check',
                    color: const Color(0xFF7C3AED),
                    sub: 'safe ya fraud',
                    onTap: () => goTab(1),
                  ),
                  BigButton(
                    icon: Icons.sos,
                    label: 'SOS',
                    sub: 'madad bulao',
                    color: Colors.red.shade700,
                    onTap: () => goTab(3),
                  ),
                  BigButton(
                    icon: Icons.family_restroom,
                    label: 'Family',
                    color: const Color(0xFF2563EB),
                    sub: 'alerts dekho',
                    onTap: () => goTab(4),
                  ),
                  BigButton(
                    icon: Icons.medication,
                    label: 'Medicine',
                    color: const Color(0xFF0891B2),
                    sub: 'expiry + reminder',
                    onTap: () => push(const MedicinePage()),
                  ),
                  BigButton(
                    icon: Icons.menu_book,
                    label: 'Easy Read',
                    color: const Color(0xFFB45309),
                    sub: 'dyslexia ke liye',
                    onTap: () => push(const EasyReadPage()),
                  ),
                  BigButton(
                    icon: Icons.history,
                    label: 'History',
                    color: const Color(0xFF475569),
                    sub: 'purane scan',
                    onTap: () => push(const HistoryScreen()),
                  ),
                  BigButton(
                    icon: Icons.settings,
                    label: 'Settings',
                    color: const Color(0xFF334155),
                    sub: 'bhasha, text, awaaz',
                    onTap: () => push(const SettingsPage()),
                  ),
                  BigButton(
                    icon: Icons.qr_code_scanner,
                    label: 'UPI QR Reader',
                    color: const Color(0xFF047857),
                    sub: 'amount suno',
                    onTap: () => push(const ScanPage(initialMode: 'qr')),
                  ),
                  BigButton(
                    icon: Icons.currency_rupee,
                    label: 'Note Reader',
                    color: const Color(0xFF65A30D),
                    sub: 'note kitna hai',
                    onTap: () => push(const ScanPage(initialMode: 'currency')),
                  ),
                  BigButton(
                    icon: Icons.signpost,
                    label: 'Board Reader',
                    color: const Color(0xFF0F766E),
                    sub: 'bus / signboard',
                    onTap: () => push(const ScanPage(initialMode: 'signboard')),
                  ),
                  BigButton(
                    icon: Icons.call,
                    label: 'Call Family',
                    sub: 'phone karo',
                    color: Colors.green.shade700,
                    onTap: callFamily,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
